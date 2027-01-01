import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_services.dart';
import '../../app/theme.dart';
import '../../audio/sounds.dart';
import '../../audio/voice.dart';
import '../../characters/cast.dart';
import '../../characters/cast_scope.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../rewards/celebration.dart';
import '../../widgets/answer_feedback.dart';
import '../../widgets/big_round_button.dart';
import '../../widgets/screen_fit.dart';
import 'scene_choice_pack.dart';
import 'scene_choice_session.dart';
import '../../widgets/grow_to_fit.dart';
import '../../widgets/game_frame.dart';

/// Draws the picture of a choice or a scene from its key.
typedef ScenePictureBuilder = Widget Function(String key, double size);

/// "Look or listen, then pick": Yako shows a picture or tells a short story,
/// and the child picks the right answer from big picture cards. Reused for
/// any [SceneChoicePack] (feelings, good manners...).
class SceneChoiceScreen extends StatefulWidget {
  const SceneChoiceScreen({
    super.key,
    required this.assetPath,
    required this.questionKey,
    required this.question,
    required this.praiseKey,
    required this.praise,
    required this.picture,
    this.color = YakoColors.terracotta,
    this.pack,
    this.random,
  });

  final String assetPath;

  /// What Yako asks when a scene has no story of its own, and its ARB key
  /// (clip `ui/<key>.mp3`).
  final String questionKey;
  final String Function(AppLocalizations l10n) question;

  /// What Yako says after the right answer, and its ARB key.
  final String praiseKey;
  final String Function(AppLocalizations l10n) praise;

  /// Draws choice pictures and scene icons.
  final ScenePictureBuilder picture;
  final Color color;

  /// Injected in tests; loaded from [assetPath] otherwise.
  final SceneChoicePack? pack;
  final Random? random;

  @override
  State<SceneChoiceScreen> createState() => _SceneChoiceScreenState();
}

class _SceneChoiceScreenState extends State<SceneChoiceScreen> {
  SceneChoicePack? _pack;
  SceneChoiceSession? _session;
  final Map<String, int> _wobbles = {};
  bool _hint = false;

  AppServices get _services => AppServices.of(context);
  String get _lang => Localizations.localeOf(context).languageCode;

  @override
  void initState() {
    super.initState();
    final pack = widget.pack;
    if (pack != null) {
      _pack = pack;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _start();
      });
    } else {
      SceneChoicePack.load(widget.assetPath).then((p) {
        if (!mounted) return;
        _pack = p;
        _start();
      });
    }
  }

  void _say(String text, List<String> clips) =>
      _services.voice.say(Utterance(text, clips: clips), language: _lang);

  String _ui(String key) => 'assets/audio/$_lang/ui/$key.mp3';

  void _start() {
    final band = _services.settings.ageBand;
    setState(() {
      _session = SceneChoiceSession(
        pack: _pack!,
        choices: sceneChoicesFor(band),
        errorless: band.errorless,
        stories: !band.errorless,
        random: widget.random,
      );
      _hint = false;
      _wobbles.clear();
    });
    _askScene();
  }

  /// The scene's own sentence, or null to ask the general question. The
  /// sentences and their clips name Yako, so they only fit while he plays
  /// himself; the picture tells the story for everyone else.
  String? _storyText(Scene scene) {
    final text = scene.promptText(_lang);
    if (text == null) return null;
    final yakoPlays =
        CastScope.of(context).playing(GameCharacter.yako) == GameCharacter.yako;
    final namesYako = text.contains('Yako') || text.contains('ياكو');
    return namesYako && !yakoPlays ? null : text;
  }

  void _askScene() {
    final scene = _session!.current;
    final story = _storyText(scene);
    if (story != null) {
      _say(story, [_pack!.sceneClip(_lang, scene)]);
    } else {
      final l10n = AppLocalizations.of(context);
      _say(widget.question(l10n), [_ui(widget.questionKey)]);
    }
  }

  void _tap(SceneChoiceOption option) {
    final session = _session!;
    final l10n = AppLocalizations.of(context);
    final word = option.word(_lang);
    final clip = _pack!.choiceClip(_lang, option);
    switch (session.tap(option)) {
      case SceneOutcome.correct:
        final done = session.isFinished;
        _say(
          '$word! ${widget.praise(l10n)}${done ? ' ${l10n.celebration}' : ''}',
          [clip, _ui(widget.praiseKey), if (done) _ui('celebration')],
        );
        _services.sounds.play(Sfx.correct);
        if (done) unawaited(celebrateFinish(context));
        _hint = false;
      case SceneOutcome.tryAgain:
        _say('$word? ${l10n.valuesLookAgain}', [clip, _ui('valuesLookAgain')]);
        _services.sounds.play(Sfx.tryAgain);
        _wobbles[option.id] = (_wobbles[option.id] ?? 0) + 1;
        _hint = session.wrongTaps >= 2;
      case SceneOutcome.explored:
        // Toddlers: name the card they chose, then show the right one.
        _say(word, [clip]);
        _services.sounds.play(Sfx.tap);
        _hint = true;
      case SceneOutcome.ignored:
        _services.sounds.play(Sfx.tap);
        return;
    }
    setState(() {});
  }

  void _next() {
    setState(() {
      _session!.next();
      _hint = false;
      _wobbles.clear();
    });
    _askScene();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final session = _session;
    final short = isShortScreen(context);
    return Scaffold(
      backgroundColor: Color.lerp(YakoColors.sand, widget.color, 0.1),
      body: SafeArea(
        child: session == null
            ? const Center(child: CircularProgressIndicator())
            : GameFrame(
                sideWidth: 160,
                topBar: [
                  BigRoundButton(
                    icon: Icons.home_rounded,
                    label: l10n.homeButton,
                    color: YakoColors.olive,
                    onPressed: () {
                      _services.voice.stop();
                      Navigator.of(context).pop();
                    },
                  ),
                  Expanded(child: Center(child: _scenePicture(l10n, session))),
                  _actionButton(l10n, session),
                ],
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Material(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(24),
                        onTap: _askScene,
                        child: Padding(
                          padding: EdgeInsets.all(short ? 8 : 14),
                          child: Text(
                            _storyText(session.current) ??
                                widget.question(l10n),
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: short ? 20 : 24),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, box) {
                        // All cards fit on screen, even on a phone held
                        // sideways: no answer is cut off.
                        const gap = 20.0;
                        const pad = 16.0;
                        final grid = fitCardGrid(
                          count: session.options.length,
                          area: Size(
                            box.maxWidth - 2 * pad,
                            box.maxHeight - 2 * pad,
                          ),
                          gap: gap,
                          maxSide: SceneChoiceCard.maxSide,
                        );
                        final side = max(grid.side, minTouchTarget);
                        return GrowToFit(
                          padding: const EdgeInsets.all(pad),
                          child: Wrap(
                            alignment: WrapAlignment.center,
                            spacing: gap,
                            runSpacing: gap,
                            children: [
                              for (final option in session.options)
                                SceneChoiceCard(
                                  key: ValueKey(option.id),
                                  size: side,
                                  picture: widget.picture(
                                    option.picture,
                                    SceneChoiceCard.pictureSizeFor(side),
                                  ),
                                  label: option.word(_lang),
                                  color: widget.color,
                                  right:
                                      session.isSolved &&
                                      option.id == session.current.answer,
                                  glow:
                                      _hint &&
                                      !session.isSolved &&
                                      option.id == session.current.answer,
                                  wobbles: _wobbles[option.id] ?? 0,
                                  onTap: () => _tap(option),
                                ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  /// Yako's picture, or the story's picture until it is solved; then Yako
  /// showing the answer pops in.
  Widget _scenePicture(AppLocalizations l10n, SceneChoiceSession session) {
    final scene = session.current;
    final asset = session.isSolved ? scene.revealAsset : scene.yakoAsset;
    // On a short screen the scene is no taller than the buttons beside it.
    final size = isShortScreen(context)
        ? 160.0
        : (MediaQuery.sizeOf(context).height * 0.27).clamp(150.0, 240.0);
    final Widget child;
    if (asset != null) {
      child = Image.asset(
        asset,
        // The painted tales show Yako himself, so his face answers them,
        // whoever the child plays as.
        bundle: scene.isStory ? rootBundle : null,
        key: ValueKey('${scene.id}:$asset'),
        height: size,
        excludeFromSemantics: true,
      );
    } else {
      child = Container(
        key: ValueKey('${scene.id}:icon'),
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(size * 0.14),
          border: Border.all(color: widget.color, width: 4),
        ),
        alignment: Alignment.center,
        child: widget.picture(scene.icon!, size - 14),
      );
    }
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return AnimatedSwitcher(
      duration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 350),
      transitionBuilder: (child, animation) => ScaleTransition(
        scale: CurvedAnimation(parent: animation, curve: Curves.elasticOut),
        child: child,
      ),
      child: child,
    );
  }

  Widget _actionButton(AppLocalizations l10n, SceneChoiceSession s) {
    if (s.isFinished) {
      return BigRoundButton(
        icon: Icons.replay_rounded,
        label: l10n.playAgainButton,
        color: YakoColors.terracotta,
        onPressed: _start,
      );
    }
    if (s.isSolved) {
      // Toddlers have to find the way on by themselves: it breathes.
      return Pulse(
        active: _services.settings.ageBand.errorless,
        child: BigRoundButton(
          icon: Icons.arrow_forward_rounded,
          label: l10n.nextButton,
          color: widget.color,
          onPressed: _next,
        ),
      );
    }
    return BigRoundButton(
      icon: Icons.volume_up_rounded,
      label: l10n.repeatButton,
      color: YakoColors.terracotta,
      onPressed: _askScene,
    );
  }
}

/// A big answer card: the picture carries the meaning, the word is for
/// grown-ups reading along. Bounces when right, wobbles gently otherwise.
class SceneChoiceCard extends StatelessWidget {
  const SceneChoiceCard({
    super.key,
    required this.picture,
    required this.label,
    required this.color,
    required this.right,
    required this.glow,
    this.wobbles = 0,
    required this.onTap,
    this.size = maxSide,
  });

  /// Card size when there is room.
  static const double maxSide = 170;

  /// Below this size the word is left out, so the picture stays big (the
  /// word is still read out and given to screen readers).
  static const double labelMinSide = 130;

  /// Picture size inside a card [side] wide.
  static double pictureSizeFor(double side) =>
      side >= labelMinSide ? side - 74 : side - 40;

  final double size;
  final Widget picture;
  final String label;
  final Color color;
  final bool right;
  final bool glow;

  /// Goes up on each "try again", to wobble the card.
  final int wobbles;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: AnswerFeedback(
        correct: right,
        wrongs: wobbles,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: right || glow ? const Color(0xFFD9A441) : Colors.white,
              width: 5,
            ),
          ),
          child: Material(
            color: right ? Color.lerp(Colors.white, color, 0.15) : Colors.white,
            borderRadius: BorderRadius.circular(24),
            elevation: right || glow ? 10 : 3,
            child: InkWell(
              borderRadius: BorderRadius.circular(24),
              onTap: onTap,
              child: Container(
                width: size - 10,
                constraints: BoxConstraints(minHeight: size - 10),
                padding: EdgeInsets.all(size >= labelMinSide ? 12 : 10),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    picture,
                    if (size >= labelMinSide) ...[
                      const SizedBox(height: 8),
                      ExcludeSemantics(
                        child: Text(
                          label,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 20),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
