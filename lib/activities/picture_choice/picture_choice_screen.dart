import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../app/app_services.dart';
import '../../app/theme.dart';
import '../../audio/voice.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../learning/adaptive_difficulty.dart';
import '../../widgets/big_round_button.dart';
import '../../widgets/yako_image.dart';
import '../tap_choice/tap_choice_session.dart';
import 'picture.dart';
import 'picture_choice_session.dart';
import 'picture_game.dart';
import '../../rewards/celebration.dart';

/// Screen of the picture-choice template: an optional row of pictures with a
/// gap, and big picture cards to choose from. See [PictureGame].
class PictureChoiceScreen extends StatefulWidget {
  const PictureChoiceScreen({
    super.key,
    required this.game,
    this.random,
    this.rounds = 5,
  });

  final PictureGame game;
  final Random? random;
  final int rounds;

  @override
  State<PictureChoiceScreen> createState() => _PictureChoiceScreenState();
}

class _PictureChoiceScreenState extends State<PictureChoiceScreen> {
  PictureChoiceSession? _session;
  String _sessionId = '';
  YakoPose _yako = YakoPose.curious;
  bool _celebrating = false;
  Timer? _next;

  /// Bumped to replay a card's wobble or bounce.
  final Map<int, int> _wobbles = {};
  int? _popped;

  PictureGame get _config => widget.game;
  AppServices get _services => AppServices.of(context);
  String get _lang => Localizations.localeOf(context).languageCode;
  int? get _profileId => _services.settings.activeProfile?.id;
  String get _difficultyKey => 'difficulty.${_config.id}.${_profileId ?? 0}';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_session != null || _sessionId.isNotEmpty) return;
    _sessionId = 'loading';
    _services.db.readSetting(_difficultyKey).then((saved) {
      if (!mounted) return;
      final level = (int.tryParse(saved ?? '') ?? AdaptiveDifficulty.minLevel)
          .clamp(AdaptiveDifficulty.minLevel, AdaptiveDifficulty.maxLevel);
      _start(AdaptiveDifficulty(level: level));
    });
  }

  @override
  void dispose() {
    _next?.cancel();
    super.dispose();
  }

  void _start(AdaptiveDifficulty difficulty) {
    setState(() {
      _sessionId = DateTime.now().microsecondsSinceEpoch.toString();
      _session = PictureChoiceSession(
        makePuzzle: _config.makePuzzle,
        totalRounds: widget.rounds,
        difficulty: difficulty,
        errorless: _services.settings.ageBand.errorless,
        random: widget.random,
      );
      _celebrating = false;
      _popped = null;
      _wobbles.clear();
      _yako = YakoPose.curious;
    });
    _ask();
  }

  void _say(String text, List<String> clips) =>
      _services.voice.say(Utterance(text, clips: clips), language: _lang);

  String _ui(String key) => 'assets/audio/$_lang/ui/$key.mp3';

  void _ask() {
    final session = _session;
    if (session == null || _celebrating) return;
    final l10n = AppLocalizations.of(context);
    final puzzle = session.current;
    _say(_config.question(l10n, puzzle), [_ui(_config.questionKey(puzzle))]);
  }

  void _onTap(int index) {
    final session = _session;
    if (session == null) return;
    final l10n = AppLocalizations.of(context);
    final puzzle = session.current;
    switch (session.tap(index)) {
      case TapOutcome.correct:
        unawaited(
          _services.db.recordAttempt(
            profileId: _profileId,
            skillId: puzzle.skill,
            sessionId: _sessionId,
            correct: session.firstTry,
          ),
        );
        _say(l10n.praiseGreat, [_ui('praiseGreat')]);
        setState(() {
          _popped = index;
          _yako = YakoPose.laughing;
        });
        _next = Timer(const Duration(milliseconds: 1800), _advance);
      case TapOutcome.tryAgain:
        _ask();
        setState(() {
          _wobbles[index] = (_wobbles[index] ?? 0) + 1;
          _yako = YakoPose.thinking;
        });
      case TapOutcome.explored:
        // Toddlers: name what they tapped. Still a good tap.
        final picture = puzzle.choices[index];
        final (String name, String clip) = switch (_config) {
          _ when picture.count > 1 => (
            '${picture.count}',
            'assets/audio/$_lang/numbers/${picture.count}.mp3',
          ),
          PictureGame(:final nameOf?, :final nameKey?) => (
            nameOf(l10n, picture),
            _ui(nameKey(picture)),
          ),
          _ => (
            colorName(l10n, picture.color),
            _ui('color${_capitalized(picture.color.name)}'),
          ),
        };
        _say(name, [clip]);
        setState(() {
          _wobbles[index] = (_wobbles[index] ?? 0) + 1;
          _yako = YakoPose.happy;
        });
      case TapOutcome.ignored:
        break;
    }
  }

  static String _capitalized(String s) => s[0].toUpperCase() + s.substring(1);

  void _advance() {
    if (!mounted) return;
    final session = _session!;
    unawaited(
      _services.db.writeSetting(_difficultyKey, '${session.difficulty.level}'),
    );
    if (session.isFinished) {
      final l10n = AppLocalizations.of(context);
      _say(l10n.celebration, [_ui('celebration')]);
      unawaited(celebrateFinish(context));
      setState(() {
        _celebrating = true;
        _yako = YakoPose.jumping;
      });
      return;
    }
    session.next();
    setState(() {
      _popped = null;
      _wobbles.clear();
      _yako = YakoPose.curious;
    });
    _ask();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final session = _session;
    return Scaffold(
      backgroundColor: const Color(0xFFEFF3E0),
      body: SafeArea(
        child: session == null
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        BigRoundButton(
                          icon: Icons.home_rounded,
                          label: l10n.homeButton,
                          color: YakoColors.olive,
                          onPressed: () {
                            _services.voice.stop();
                            Navigator.of(context).pop();
                          },
                        ),
                        Expanded(
                          child: Center(child: YakoImage(_yako, height: 120)),
                        ),
                        if (!_celebrating)
                          BigRoundButton(
                            icon: Icons.volume_up_rounded,
                            label: l10n.repeatButton,
                            color: YakoColors.terracotta,
                            onPressed: _ask,
                          ),
                      ],
                    ),
                  ),
                  if (_celebrating)
                    Expanded(
                      child: Center(
                        child: BigRoundButton(
                          icon: Icons.replay_rounded,
                          label: l10n.playAgainButton,
                          size: 140,
                          onPressed: () => _start(session.difficulty),
                        ),
                      ),
                    )
                  else ...[
                    if (session.current.prompt.isNotEmpty)
                      Expanded(
                        flex: 2,
                        child: _PromptRow(
                          key: ValueKey('prompt${session.roundIndex}'),
                          pictures: session.current.prompt,
                          answer: _popped == null
                              ? null
                              : session.current.choices[_popped!],
                        ),
                      ),
                    Expanded(
                      flex: 3,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            for (final (i, picture)
                                in session.current.choices.indexed)
                              Flexible(
                                child: ChoiceCard(
                                  key: ValueKey('${session.roundIndex}/$i'),
                                  picture: picture,
                                  wobbles: _wobbles[i] ?? 0,
                                  popped: _popped == i,
                                  onTap: () => _onTap(i),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
      ),
    );
  }
}

/// The puzzle row, read in the language's direction; the gap fills with the
/// right picture once it is found.
class _PromptRow extends StatelessWidget {
  const _PromptRow({super.key, required this.pictures, this.answer});

  final List<Picture?> pictures;
  final Picture? answer;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (final picture in pictures)
            Flexible(
              child: AspectRatio(
                aspectRatio: 1,
                child: Container(
                  margin: const EdgeInsets.all(4),
                  constraints: const BoxConstraints(maxWidth: 140),
                  decoration: BoxDecoration(
                    color: picture == null && answer == null
                        ? const Color(0x22C8643B)
                        : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: picture == null
                        ? Border.all(color: YakoColors.terracotta, width: 3)
                        : null,
                  ),
                  padding: const EdgeInsets.all(8),
                  child: switch (picture ?? answer) {
                    final Picture p => PictureView(p),
                    null => const FittedBox(
                      child: Text(
                        '?',
                        style: TextStyle(
                          fontFamily: 'Andika',
                          fontWeight: FontWeight.w700,
                          color: YakoColors.terracotta,
                        ),
                      ),
                    ),
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A big tappable picture card. Shakes gently when [wobbles] goes up and
/// bounces when [popped].
class ChoiceCard extends StatefulWidget {
  const ChoiceCard({
    super.key,
    required this.picture,
    required this.onTap,
    this.wobbles = 0,
    this.popped = false,
  });

  /// Cards stay well above the 72 px minimum touch target.
  static const double minSize = 120;
  static const double maxSize = 220;

  final Picture picture;
  final VoidCallback onTap;
  final int wobbles;
  final bool popped;

  @override
  State<ChoiceCard> createState() => _ChoiceCardState();
}

class _ChoiceCardState extends State<ChoiceCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 400),
  );

  @override
  void didUpdateWidget(ChoiceCard old) {
    super.didUpdateWidget(old);
    if (widget.wobbles != old.wobbles) _shake.forward(from: 0);
  }

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final side = min(
          c.maxWidth,
          c.maxHeight,
        ).clamp(ChoiceCard.minSize, ChoiceCard.maxSize).toDouble();
        return Center(
          child: AnimatedBuilder(
            animation: _shake,
            builder: (context, child) => Transform.rotate(
              angle: sin(_shake.value * pi * 4) * 0.1 * (1 - _shake.value),
              child: child,
            ),
            child: AnimatedScale(
              scale: widget.popped ? 1.12 : 1,
              duration: const Duration(milliseconds: 200),
              curve: Curves.elasticOut,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Material(
                  color: Colors.white,
                  elevation: widget.popped ? 8 : 3,
                  borderRadius: BorderRadius.circular(28),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(28),
                    onTap: widget.onTap,
                    child: Container(
                      width: side - 16,
                      height: side - 16,
                      padding: const EdgeInsets.all(14),
                      decoration: widget.popped
                          ? BoxDecoration(
                              borderRadius: BorderRadius.circular(28),
                              border: Border.all(
                                color: YakoColors.olive,
                                width: 6,
                              ),
                            )
                          : null,
                      child: PictureView(widget.picture),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
