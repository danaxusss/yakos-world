import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../app/app_services.dart';
import '../../audio/sounds.dart';
import '../../audio/voice.dart';
import '../../characters/friends.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../rewards/celebration.dart';
import '../../widgets/friend_game_bar.dart';
import '../../widgets/shape_symbol.dart';
import '../spot_difference/spot_difference.dart';
import 'code_breaker.dart';
import '../../widgets/grow_to_fit.dart';
import '../../widgets/screen_fit.dart';
import '../../widgets/game_frame.dart';

/// How long a cracked code stays in view before the next one.
const Duration codeRoundPause = Duration(milliseconds: 2200);

const Color _starColor = Color(0xFFF2B705);

/// Colour (Okabe–Ito, colour-blind friendly) and shape of each code colour.
/// The shape tells the colours apart without seeing colour.
extension CodeColourLook on CodeColour {
  Color get color => switch (this) {
    CodeColour.red => const Color(0xFFD55E00),
    CodeColour.blue => const Color(0xFF0072B2),
    CodeColour.yellow => const Color(0xFFF0E442),
    CodeColour.green => const Color(0xFF009E73),
  };

  SpotShape get shape => switch (this) {
    CodeColour.red => SpotShape.triangle,
    CodeColour.blue => SpotShape.square,
    CodeColour.yellow => SpotShape.circle,
    CodeColour.green => SpotShape.diamond,
  };

  String label(AppLocalizations l10n) => switch (this) {
    CodeColour.red => l10n.colorRed,
    CodeColour.blue => l10n.colorBlue,
    CodeColour.yellow => l10n.colorYellow,
    CodeColour.green => l10n.colorGreen,
  };
}

/// "Colour code": a gentle Mastermind (idea only, written from scratch).
/// Yako hides three colours; the child guesses as often as they like. A
/// star is the right colour in the right place, a ring the right colour in
/// the wrong place. After five tries a hint locks one right colour. No
/// timer, no limit.
class CodeBreakerScreen extends StatefulWidget {
  const CodeBreakerScreen({super.key, this.random, this.rounds = 3});

  final Random? random;
  final int rounds;

  @override
  State<CodeBreakerScreen> createState() => _CodeBreakerScreenState();
}

class _CodeBreakerScreenState extends State<CodeBreakerScreen> {
  CodeSession? _session;
  String _sessionId = '';
  FriendReaction _reaction = FriendReaction.hello;
  bool _celebrating = false;
  Timer? _next;

  AppServices get _services => AppServices.of(context);
  String get _lang => Localizations.localeOf(context).languageCode;
  int? get _profileId => _services.settings.activeProfile?.id;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_session == null) _start();
  }

  @override
  void dispose() {
    _next?.cancel();
    super.dispose();
  }

  void _start() {
    _next?.cancel();
    _sessionId = DateTime.now().microsecondsSinceEpoch.toString();
    _session = CodeSession(totalRounds: widget.rounds, random: widget.random);
    _celebrating = false;
    _reaction = _reaction.next(YakoMotion.wave);
    _ask();
  }

  void _say(String text, String key) => _services.voice.say(
    Utterance(text, clips: ['assets/audio/$_lang/ui/$key.mp3']),
    language: _lang,
  );

  void _ask() {
    if (_session == null || _celebrating) return;
    final l10n = AppLocalizations.of(context);
    _say(l10n.codeInstruction, 'codeInstruction');
  }

  void _pick(CodeColour colour) {
    _services.sounds.play(Sfx.tap);
    setState(() => _session!.pick(colour));
  }

  void _clear(int slot) {
    _services.sounds.play(Sfx.tap);
    setState(() => _session!.clear(slot));
  }

  void _check() {
    final session = _session!;
    final l10n = AppLocalizations.of(context);
    final score = session.check();
    if (score == null) {
      _services.sounds.play(Sfx.tap);
      return;
    }
    final solved = session.isSolved;
    unawaited(
      _services.db.recordAttempt(
        profileId: _profileId,
        skillId: 'logic.code_breaker',
        sessionId: _sessionId,
        correct: solved,
      ),
    );
    if (solved) {
      _services.sounds.play(Sfx.correct);
      _say(l10n.codeSolved, 'codeSolved');
      setState(() => _reaction = _reaction.next(YakoMotion.celebrate));
      _next = Timer(codeRoundPause, _advance);
      return;
    }
    _services.sounds.play(Sfx.tap);
    if (session.hintDue) {
      session.hint();
      _say(l10n.codeHint, 'codeHint');
    } else {
      _say(l10n.codeKeepGoing, 'codeKeepGoing');
    }
    setState(() => _reaction = _reaction.next(YakoMotion.encourage));
  }

  void _advance() {
    if (!mounted) return;
    final session = _session!;
    if (session.isFinished) {
      final l10n = AppLocalizations.of(context);
      _say(l10n.celebration, 'celebration');
      unawaited(celebrateFinish(context));
      setState(() {
        _celebrating = true;
        _reaction = _reaction.next(YakoMotion.celebrate);
      });
      return;
    }
    setState(() {
      session.next();
      _reaction = _reaction.next(YakoMotion.idle);
    });
  }

  @override
  Widget build(BuildContext context) {
    final session = _session!;
    final l10n = AppLocalizations.of(context);
    final List<Widget> body;
    if (_celebrating) {
      body = [
        Expanded(child: PlayAgainButton(onPressed: () => setState(_start))),
      ];
    } else {
      final guesses = session.guesses.reversed.toList();
      // The guesses and the controls sit together in the middle of the
      // screen; the list of guesses grows upwards and scrolls once full.
      final controls = <Widget>[
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < session.slots; i++)
              _Slot(
                key: ValueKey('slot$i'),
                colour: session.current[i],
                hinted: session.hinted.contains(i),
                onTap: () => _clear(i),
              ),
            const SizedBox(width: 12),
            Semantics(
              button: true,
              label: l10n.codeCheck,
              child: GestureDetector(
                key: const ValueKey('check'),
                onTap: _check,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: session.isFull
                        ? const Color(0xFF3FAE5A)
                        : const Color(0xFFB8C7B0),
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    color: Colors.white,
                    size: 52,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (final c in session.palette)
              Semantics(
                button: true,
                label: c.label(l10n),
                child: GestureDetector(
                  key: ValueKey('colour_${c.name}'),
                  onTap: () => _pick(c),
                  child: Container(
                    width: 80,
                    height: 80,
                    margin: const EdgeInsets.all(6),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: const Color(0x33000000),
                        width: 2,
                      ),
                    ),
                    child: ShapeSymbol(shape: c.shape, color: c.color),
                  ),
                ),
              ),
          ],
        ),
      ];
      body = [
        Expanded(
          child: isShortScreen(context)
              ? Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: ListView(
                        // Newest guess sits just above the guess being built.
                        reverse: true,
                        shrinkWrap: true,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        children: [
                          for (final g in guesses) _GuessRow(guess: g),
                        ],
                      ),
                    ),
                    ...controls,
                  ],
                )
              // Roomy screens: everything grows together, with the last five
              // guesses in view.
              : GrowToFit(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  maxScale: 1.7,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final g in guesses.take(5).toList().reversed)
                        _GuessRow(guess: g),
                      ...controls,
                    ],
                  ),
                ),
        ),
        const SizedBox(height: 8),
      ];
    }
    return Scaffold(
      backgroundColor: const Color(0xFFEFF2FA),
      body: SafeArea(
        child: GameFrame.friend(
          friendBar: FriendGameBar(
            friend: Friend.qonfod,
            reaction: _reaction,
            friendHeight: 100,
            onRepeat: _celebrating ? null : _ask,
          ),
          children: [
            ...body,
            RoundStars(
              total: session.totalRounds,
              earned: session.finishedRounds,
            ),
          ],
        ),
      ),
    );
  }
}

/// A place of the guess being built. Tap to empty it; a hinted place shows
/// a little star and cannot be emptied.
class _Slot extends StatelessWidget {
  const _Slot({
    super.key,
    required this.colour,
    required this.hinted,
    required this.onTap,
  });

  final CodeColour? colour;
  final bool hinted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = colour;
    return Semantics(
      button: true,
      label: c == null ? l10n.codeEmptySlot : c.label(l10n),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 76,
          height: 76,
          margin: const EdgeInsets.all(4),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: hinted ? _starColor : const Color(0x55000000),
              width: hinted ? 4 : 2,
            ),
          ),
          child: c == null
              ? const SizedBox.expand()
              : ShapeSymbol(shape: c.shape, color: c.color),
        ),
      ),
    );
  }
}

/// An earlier guess and its stars and rings.
class _GuessRow extends StatelessWidget {
  const _GuessRow({required this.guess});

  final CodeGuess guess;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final score = guess.score;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (final c in guess.colours)
            Semantics(
              label: c.label(l10n),
              child: SizedBox.square(
                dimension: 44,
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: ShapeSymbol(shape: c.shape, color: c.color),
                ),
              ),
            ),
          const SizedBox(width: 16),
          for (var i = 0; i < score.stars; i++)
            Semantics(
              label: l10n.codeStar,
              child: const Icon(
                Icons.star_rounded,
                key: ValueKey('feedbackStar'),
                color: _starColor,
                size: 34,
              ),
            ),
          for (var i = 0; i < score.circles; i++)
            Semantics(
              label: l10n.codeCircle,
              child: Container(
                key: const ValueKey('feedbackCircle'),
                width: 26,
                height: 26,
                margin: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFF4A4A4A), width: 4),
                ),
              ),
            ),
          // Keeps rows the same width whatever the feedback.
          for (
            var i = score.stars + score.circles;
            i < guess.colours.length;
            i++
          )
            const SizedBox(width: 34),
        ],
      ),
    );
  }
}
