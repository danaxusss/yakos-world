import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../app/app_services.dart';
import '../../app/theme.dart';
import '../../audio/sounds.dart';
import '../../audio/voice.dart';
import '../../characters/friends.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../rewards/celebration.dart';
import '../../widgets/friend_game_bar.dart';
import '../../widgets/picture_art.dart';
import '../tap_choice/tap_choice_session.dart';
import 'picture_catalog.dart';
import 'picture_pick.dart';

/// A picture-pick activity: its content, its friend and what is asked.
/// Screen, session and progress are shared (see [PicturePickScreen]).
class PicturePickGame {
  const PicturePickGame({
    required this.id,
    required this.friend,
    required this.load,
    required this.question,
    required this.questionKey,
    this.color = const Color(0xFFEFF3E0),
  });

  final String id;

  /// The island friend who cheers in this game.
  final Friend friend;

  /// Loads the content for a language and returns the round maker.
  final Future<PickMaker> Function(String language) load;

  /// What is asked each round. For a [LetterPrompt], [sound] is the letter's
  /// sound, said by its own clip after the `ui/<questionKey>` clip.
  final String Function(AppLocalizations l10n, String sound) question;
  final String questionKey;
  final Color color;
}

/// How long a group to remember stays on screen before one picture goes.
const Duration lookTime = Duration(milliseconds: 3500);

/// Screen of the picture-pick template: a prompt on top (a letter, a picture
/// or a group to remember) and big picture cards to choose from.
class PicturePickScreen extends StatefulWidget {
  const PicturePickScreen({
    super.key,
    required this.game,
    this.random,
    this.rounds = 5,
  });

  final PicturePickGame game;
  final Random? random;
  final int rounds;

  @override
  State<PicturePickScreen> createState() => _PicturePickScreenState();
}

class _PicturePickScreenState extends State<PicturePickScreen> {
  PickMaker? _maker;
  PicturePickSession? _session;
  String? _language;
  String _sessionId = '';
  FriendReaction _reaction = FriendReaction.hello;
  bool _celebrating = false;
  bool _looking = false;
  int? _popped;
  final Map<int, int> _wobbles = {};
  Timer? _next;
  Timer? _look;

  PicturePickGame get _game => widget.game;
  AppServices get _services => AppServices.of(context);
  String get _lang => _language!;
  int? get _profileId => _services.settings.activeProfile?.id;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final language = Localizations.localeOf(context).languageCode;
    if (language == _language) return;
    _language = language;
    _game.load(language).then((maker) {
      if (!mounted) return;
      _maker = maker;
      _start();
    });
  }

  @override
  void dispose() {
    _next?.cancel();
    _look?.cancel();
    super.dispose();
  }

  void _start() {
    setState(() {
      _sessionId = DateTime.now().microsecondsSinceEpoch.toString();
      _session = PicturePickSession(
        makeRound: _maker!,
        band: _services.settings.ageBand,
        totalRounds: widget.rounds,
        random: widget.random,
      );
      _celebrating = false;
      _reaction = _reaction.next(YakoMotion.wave);
    });
    _beginRound();
  }

  void _beginRound() {
    _popped = null;
    _wobbles.clear();
    if (_session!.current.prompt is GroupPrompt) {
      _showGroup();
    } else {
      _looking = false;
      _ask();
    }
  }

  /// Shows the whole group, then takes one picture away.
  void _showGroup() {
    final l10n = AppLocalizations.of(context);
    _look?.cancel();
    setState(() => _looking = true);
    _say(l10n.gamesAMissingLook, [_ui('gamesAMissingLook')]);
    _look = Timer(lookTime, () {
      if (!mounted) return;
      _services.sounds.play(Sfx.whoosh);
      setState(() {
        _looking = false;
        _reaction = _reaction.next(YakoMotion.think);
      });
      _ask();
    });
  }

  void _say(String text, List<String> clips) =>
      _services.voice.say(Utterance(text, clips: clips), language: _lang);

  String _ui(String key) => 'assets/audio/$_lang/ui/$key.mp3';

  void _ask() {
    final session = _session;
    if (session == null || _celebrating) return;
    final l10n = AppLocalizations.of(context);
    final prompt = session.current.prompt;
    if (prompt is LetterPrompt) {
      _say(_game.question(l10n, prompt.letter.sound), [
        _ui(_game.questionKey),
        prompt.soundClip,
      ]);
    } else {
      _say(_game.question(l10n, ''), [_ui(_game.questionKey)]);
    }
  }

  /// "Say it again": a group to remember is shown again.
  void _repeat() {
    final session = _session;
    if (session == null) return;
    if (session.current.prompt is GroupPrompt && !session.isSolved) {
      _showGroup();
    } else {
      _ask();
    }
  }

  void _react(YakoMotion motion) => _reaction = _reaction.next(motion);

  void _onTap(int index) {
    final session = _session;
    if (session == null || _looking) return;
    final l10n = AppLocalizations.of(context);
    final round = session.current;
    final picture = round.choices[index];
    switch (session.tap(index)) {
      case TapOutcome.correct:
        _services.sounds.play(Sfx.correct);
        unawaited(
          _services.db.recordAttempt(
            profileId: _profileId,
            skillId: round.skill,
            sessionId: _sessionId,
            correct: session.firstTry,
          ),
        );
        final praise = [
          (l10n.praiseGreat, 'praiseGreat'),
          (l10n.praiseWellDone, 'praiseWellDone'),
          (l10n.praiseYouFoundIt, 'praiseYouFoundIt'),
        ][session.roundIndex % 3];
        _say('${picture.word(_lang)}! ${praise.$1}', [
          picture.wordClip(_lang),
          _ui(praise.$2),
        ]);
        setState(() {
          _popped = index;
          _react(YakoMotion.celebrate);
        });
        _next = Timer(const Duration(milliseconds: 2000), _advance);
      case TapOutcome.tryAgain:
        _services.sounds.play(Sfx.tryAgain);
        _ask();
        setState(() {
          _wobbles[index] = (_wobbles[index] ?? 0) + 1;
          _react(YakoMotion.encourage);
        });
      case TapOutcome.explored:
        // Toddlers: name what they tapped. Still a good tap.
        _services.sounds.play(Sfx.tap);
        _say(picture.word(_lang), [picture.wordClip(_lang)]);
        setState(() {
          _wobbles[index] = (_wobbles[index] ?? 0) + 1;
          _react(YakoMotion.giggle);
        });
      case TapOutcome.ignored:
        break;
    }
  }

  void _advance() {
    if (!mounted) return;
    final session = _session!;
    if (session.isFinished) {
      final l10n = AppLocalizations.of(context);
      _say(l10n.celebration, [_ui('celebration')]);
      unawaited(celebrateFinish(context));
      setState(() {
        _celebrating = true;
        _react(YakoMotion.celebrate);
      });
      return;
    }
    session.next();
    setState(() => _react(YakoMotion.idle));
    _beginRound();
  }

  @override
  Widget build(BuildContext context) {
    final session = _session;
    return Scaffold(
      backgroundColor: _game.color,
      body: SafeArea(
        child: session == null
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  FriendGameBar(
                    friend: _game.friend,
                    reaction: _reaction,
                    onRepeat: _celebrating ? null : _repeat,
                  ),
                  if (_celebrating)
                    Expanded(child: PlayAgainButton(onPressed: _start))
                  else
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, box) {
                          final prompt = KeyedSubtree(
                            key: ValueKey('prompt${session.roundIndex}'),
                            child: _prompt(session.current),
                          );
                          final choices = AnimatedOpacity(
                            opacity: _looking ? 0 : 1,
                            duration: const Duration(milliseconds: 300),
                            child: IgnorePointer(
                              ignoring: _looking,
                              child: _choices(session),
                            ),
                          );
                          // A phone held sideways: prompt beside the cards,
                          // so both get the full height.
                          if (box.maxHeight < 360 &&
                              box.maxWidth > box.maxHeight * 1.8) {
                            final group = session.current.prompt is GroupPrompt;
                            return Row(
                              children: [
                                Expanded(flex: group ? 1 : 2, child: prompt),
                                Expanded(flex: group ? 1 : 3, child: choices),
                              ],
                            );
                          }
                          return Column(
                            children: [
                              Expanded(flex: 2, child: prompt),
                              Expanded(flex: 3, child: choices),
                            ],
                          );
                        },
                      ),
                    ),
                  RoundStars(
                    total: session.totalRounds,
                    earned: session.finishedRounds,
                  ),
                ],
              ),
      ),
    );
  }

  Widget _prompt(PickRound round) {
    final solved = _popped != null;
    switch (round.prompt) {
      case LetterPrompt(:final letter):
        return Center(
          child: _PromptCard(
            onTap: _ask,
            child: FittedBox(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Text(
                  letter.glyph,
                  style: TextStyle(
                    fontFamily: fontFamilyFor(Locale(_lang)),
                    fontWeight: FontWeight.w700,
                    color: YakoColors.sea,
                    fontSize: 120,
                  ),
                ),
              ),
            ),
          ),
        );
      case PicturePrompt(:final picture):
        return Center(
          child: _PromptCard(
            onTap: () {
              _services.sounds.play(Sfx.tap);
              _say(picture.word(_lang), [picture.wordClip(_lang)]);
            },
            child: LayoutBuilder(
              builder: (context, c) =>
                  PictureArt(picture.asset, size: c.biggest.shortestSide),
            ),
          ),
        );
      case GroupPrompt(:final group, :final after):
        final List<PickPicture?> shown = _looking
            ? group
            : solved
            ? [
                for (final p in after) p ?? round.right,
                if (!after.contains(null)) round.right,
              ]
            : after;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (final p in shown)
                Flexible(
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      margin: const EdgeInsets.all(6),
                      constraints: const BoxConstraints(maxWidth: 150),
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: p == null
                            ? const Color(0x22C8643B)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: p == null
                            ? Border.all(color: YakoColors.terracotta, width: 3)
                            : null,
                      ),
                      child: p == null
                          ? const FittedBox(
                              child: Text(
                                '?',
                                style: TextStyle(
                                  fontFamily: 'Andika',
                                  fontWeight: FontWeight.w700,
                                  color: YakoColors.terracotta,
                                ),
                              ),
                            )
                          : LayoutBuilder(
                              builder: (context, c) => PictureArt(
                                p.asset,
                                size: c.biggest.shortestSide,
                              ),
                            ),
                    ),
                  ),
                ),
            ],
          ),
        );
    }
  }

  Widget _choices(PicturePickSession session) {
    final round = session.current;
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (final (i, picture) in round.choices.indexed)
            Flexible(
              child: PickCard(
                key: ValueKey('${session.roundIndex}/$i'),
                picture: picture,
                label: picture.word(_lang),
                // Once found, the shadow fills with colour.
                silhouette: round.silhouettes && _popped != i,
                wobbles: _wobbles[i] ?? 0,
                popped: _popped == i,
                onTap: () => _onTap(i),
              ),
            ),
        ],
      ),
    );
  }
}

class _PromptCard extends StatelessWidget {
  const _PromptCard({required this.child, required this.onTap});

  final Widget child;
  final VoidCallback onTap;

  /// The card's inside is this big when there is room.
  static const double maxSide = 180;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      // Fit the space (padding 12 inside, 8 around), so a short screen
      // gets a smaller square instead of a squashed pill.
      final side = (box.biggest.shortestSide - 40).clamp(48.0, maxSide);
      return Padding(
        padding: const EdgeInsets.all(8),
        child: Material(
          color: Colors.white,
          elevation: 3,
          borderRadius: BorderRadius.circular(28),
          child: InkWell(
            borderRadius: BorderRadius.circular(28),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: SizedBox.square(dimension: side, child: child),
            ),
          ),
        ),
      );
    },
  );
}

/// Colour of a shadow.
const Color shadowColor = Color(0xFF3D3227);

/// A big tappable picture card, drawn as a shadow when [silhouette]. Shakes
/// when [wobbles] goes up and bounces when [popped].
class PickCard extends StatefulWidget {
  const PickCard({
    super.key,
    required this.picture,
    required this.label,
    required this.onTap,
    this.silhouette = false,
    this.wobbles = 0,
    this.popped = false,
  });

  /// Cards stay well above the 72 px minimum touch target.
  static const double minSize = 120;
  static const double maxSize = 220;

  final PickPicture picture;
  final String label;
  final VoidCallback onTap;
  final bool silhouette;
  final int wobbles;
  final bool popped;

  @override
  State<PickCard> createState() => _PickCardState();
}

class _PickCardState extends State<PickCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 400),
  );

  @override
  void didUpdateWidget(PickCard old) {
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
        ).clamp(PickCard.minSize, PickCard.maxSize).toDouble();
        Widget art = PictureArt(
          widget.picture.asset,
          size: side - 44,
          fallbackColor: widget.silhouette ? shadowColor : null,
        );
        if (widget.silhouette) {
          art = ColorFiltered(
            colorFilter: const ColorFilter.mode(shadowColor, BlendMode.srcIn),
            child: art,
          );
        }
        return Center(
          child: AnimatedBuilder(
            animation: _shake,
            builder: (context, child) => Transform.rotate(
              angle: sin(_shake.value * pi * 4) * 0.1 * (1 - _shake.value),
              child: child,
            ),
            child: AnimatedScale(
              scale: widget.popped ? 1.12 : 1,
              duration: const Duration(milliseconds: 250),
              curve: Curves.elasticOut,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Semantics(
                  button: true,
                  label: widget.label,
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
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 400),
                          child: KeyedSubtree(
                            key: ValueKey(widget.silhouette),
                            child: art,
                          ),
                        ),
                      ),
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
