import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../app/app_services.dart';
import '../../app/theme.dart';
import '../../audio/sounds.dart';
import '../../audio/synth.dart';
import '../../audio/tone_player.dart';
import '../../audio/voice.dart';
import '../../characters/friends.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../rewards/celebration.dart';
import '../../widgets/big_round_button.dart';
import '../../widgets/prop_picture.dart';
import 'loud_quiet.dart';

const Color _musicColor = Color(0xFFC94F6D);

/// The drum note both drums play: only the loudness changes.
const String loudQuietNote = 'D3';

/// "Loud and quiet" on Music Studio: Mimi asks for a loud or a quiet beat
/// (or plays one for older children to copy) and the child plays it on the
/// big loud drum or the small quiet drum.
class LoudQuietScreen extends StatefulWidget {
  const LoudQuietScreen({super.key, this.random});

  final Random? random;

  @override
  State<LoudQuietScreen> createState() => _LoudQuietScreenState();
}

class _LoudQuietScreenState extends State<LoudQuietScreen> {
  static const Duration beatGap = Duration(milliseconds: 750);

  LoudQuietSession? _session;
  late final TonePlayer _tones = createTonePlayer();
  final List<Timer> _timers = [];
  bool _mimiPlaying = false;
  bool _celebrating = false;
  YakoMotion _mimi = YakoMotion.wave;
  final Map<Loudness, int> _hits = {Loudness.loud: 0, Loudness.quiet: 0};

  AppServices get _services => AppServices.of(context);
  String get _lang => Localizations.localeOf(context).languageCode;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _start();
    });
  }

  @override
  void dispose() {
    _cancelTimers();
    _tones.dispose();
    super.dispose();
  }

  void _cancelTimers() {
    for (final t in _timers) {
      t.cancel();
    }
    _timers.clear();
  }

  void _later(Duration delay, VoidCallback action) => _timers.add(
    Timer(delay, () {
      if (mounted) action();
    }),
  );

  void _say(String text, String key) => _services.voice.say(
    Utterance(text, clips: ['assets/audio/$_lang/ui/$key.mp3']),
    language: _lang,
  );

  void _start() {
    final band = _services.settings.ageBand;
    setState(() {
      _session = LoudQuietSession(
        mode: loudQuietModeFor(band),
        totalRounds: band.errorless ? 4 : 5,
        errorless: band.errorless,
        random: widget.random,
      );
      _celebrating = false;
      _mimi = YakoMotion.wave;
    });
    _ask();
  }

  String _word(AppLocalizations l10n, Loudness l) =>
      l == Loudness.loud ? l10n.gamesBLoud : l10n.gamesBQuiet;

  String _wordKey(Loudness l) =>
      l == Loudness.loud ? 'gamesBLoud' : 'gamesBQuiet';

  /// Mimi asks: says the word, or plays the beats.
  void _ask() {
    final session = _session;
    if (session == null || _celebrating) return;
    final l10n = AppLocalizations.of(context);
    _cancelTimers();
    if (session.mode == LoudQuietMode.follow) {
      final beat = session.expected;
      _say(_word(l10n, beat), _wordKey(beat));
      setState(() => _mimiPlaying = false);
      return;
    }
    _say(l10n.gamesBLoudQuietListen, 'gamesBLoudQuietListen');
    setState(() {
      _mimiPlaying = true;
      _mimi = YakoMotion.think;
    });
    const delay = Duration(milliseconds: 1600);
    final beats = session.pattern;
    for (var i = 0; i < beats.length; i++) {
      _later(delay + beatGap * i, () => _beat(beats[i]));
    }
    _later(delay + beatGap * beats.length, () {
      setState(() => _mimiPlaying = false);
    });
  }

  /// One drum beat, with a bounce of its drum.
  void _beat(Loudness drum) {
    _tones.play(Timbre.drum, loudQuietNote, volume: drum.volume);
    setState(() => _hits[drum] = _hits[drum]! + 1);
  }

  void _tap(Loudness drum) {
    _beat(drum);
    final session = _session;
    // While Mimi plays, or after the game, taps only make music.
    if (session == null || _mimiPlaying || _celebrating) return;
    final l10n = AppLocalizations.of(context);
    switch (session.tap(drum)) {
      case LoudQuietOutcome.correct:
        _services.sounds.play(Sfx.correct);
        final done = session.isFinished;
        _say(
          done ? l10n.celebration : l10n.praiseGreat,
          done ? 'celebration' : 'praiseGreat',
        );
        setState(() => _mimi = YakoMotion.celebrate);
        if (done) {
          unawaited(celebrateFinish(context));
          _later(const Duration(milliseconds: 1200), () {
            setState(() => _celebrating = true);
          });
        } else {
          _later(const Duration(milliseconds: 1800), () {
            session.next();
            setState(() => _mimi = YakoMotion.idle);
            _ask();
          });
        }
      case LoudQuietOutcome.good:
        setState(() => _mimi = YakoMotion.giggle);
      case LoudQuietOutcome.tryAgain:
        _services.sounds.play(Sfx.tryAgain);
        setState(() => _mimi = YakoMotion.encourage);
        _later(const Duration(milliseconds: 900), _ask);
      case LoudQuietOutcome.explored:
        // Toddlers: the drum just plays; Mimi gently asks again.
        setState(() => _mimi = YakoMotion.encourage);
        _later(const Duration(milliseconds: 900), _ask);
      case LoudQuietOutcome.ignored:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final session = _session;
    return Scaffold(
      backgroundColor: const Color(0xFFFBEAF0),
      body: SafeArea(
        child: Column(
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
                    child: Center(
                      child: FriendView(
                        Friend.mimi,
                        height: 120,
                        motion: _mimi,
                      ),
                    ),
                  ),
                  BigRoundButton(
                    icon: _celebrating
                        ? Icons.replay_rounded
                        : Icons.volume_up_rounded,
                    label: _celebrating
                        ? l10n.playAgainButton
                        : l10n.repeatButton,
                    color: YakoColors.terracotta,
                    onPressed: _celebrating ? _start : _ask,
                  ),
                ],
              ),
            ),
            if (session != null && session.pattern.length > 1)
              _PatternDots(
                pattern: session.pattern,
                progress: session.progress,
              ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final drum in Loudness.values)
                      Drum(
                        key: ValueKey('drum-${drum.name}'),
                        loudness: drum,
                        label: _word(l10n, drum),
                        hits: _hits[drum]!,
                        onTap: () => _tap(drum),
                      ),
                  ],
                ),
              ),
            ),
            if (session != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < session.totalRounds; i++)
                      Icon(
                        i < session.finishedRounds
                            ? Icons.music_note_rounded
                            : Icons.music_note_outlined,
                        size: 36,
                        color: _musicColor,
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The beats to copy: a big dot for loud, a small one for quiet. Played
/// beats fill in.
class _PatternDots extends StatelessWidget {
  const _PatternDots({required this.pattern, required this.progress});

  final List<Loudness> pattern;
  final int progress;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < pattern.length; i++)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Icon(
              i < progress ? Icons.circle : Icons.circle_outlined,
              size: pattern[i] == Loudness.loud ? 44 : 24,
              color: _musicColor,
            ),
          ),
      ],
    ),
  );
}

/// A drum: big and bold for loud, small and soft for quiet. Each hit makes
/// it bounce (a big bounce for loud) and sends out a ring.
class Drum extends StatelessWidget {
  const Drum({
    super.key,
    required this.loudness,
    required this.label,
    required this.hits,
    required this.onTap,
  });

  final Loudness loudness;
  final String label;
  final int hits;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final loud = loudness == Loudness.loud;
    final size = loud ? 230.0 : 140.0;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        child: TweenAnimationBuilder<double>(
          key: ValueKey(hits),
          tween: Tween(begin: hits == 0 ? 1 : 0, end: 1),
          duration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 450),
          builder: (context, t, child) {
            final bounce = sin(t * pi) * (loud ? 0.16 : 0.07);
            return Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                if (t < 1)
                  Container(
                    width: size * (1 + t * (loud ? 0.6 : 0.25)),
                    height: size * (1 + t * (loud ? 0.6 : 0.25)),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _musicColor.withValues(alpha: 1 - t),
                        width: loud ? 8 : 3,
                      ),
                    ),
                  ),
                Transform.scale(scale: 1 + bounce, child: child),
              ],
            );
          },
          child: SizedBox.square(
            dimension: size,
            child: PropPicture(
              asset: propPath(loud ? 'drum_big' : 'drum_small'),
              fallback: _DrumPainter(loud: loud),
              child: Align(
                alignment: const Alignment(0, -0.35),
                child: Icon(
                  loud ? Icons.volume_up_rounded : Icons.volume_down_rounded,
                  size: size * 0.28,
                  color: YakoColors.ink,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DrumPainter extends CustomPainter {
  const _DrumPainter({required this.loud});

  final bool loud;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final body = loud ? const Color(0xFFD64541) : const Color(0xFFF2A7B8);
    final rim = loud ? const Color(0xFF8E2A20) : const Color(0xFFC97A8C);
    final top = Rect.fromLTWH(w * 0.05, h * 0.15, w * 0.9, h * 0.35);
    final bottom = Rect.fromLTWH(w * 0.05, h * 0.6, w * 0.9, h * 0.35);
    canvas.drawRect(
      Rect.fromLTRB(top.left, top.center.dy, top.right, bottom.center.dy),
      Paint()..color = body,
    );
    canvas.drawOval(bottom, Paint()..color = body);
    canvas.drawOval(top, Paint()..color = const Color(0xFFFFF5E1));
    canvas.drawOval(
      top,
      Paint()
        ..color = rim
        ..style = PaintingStyle.stroke
        ..strokeWidth = loud ? 8 : 4,
    );
    // Zigzag cords.
    final cord = Paint()
      ..color = const Color(0xFFFFF5E1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = loud ? 4 : 2;
    final path = Path()..moveTo(top.left + w * 0.05, top.center.dy + h * 0.08);
    for (var i = 1; i <= 6; i++) {
      final x = top.left + w * 0.05 + i * (w * 0.8 / 6);
      final y = i.isOdd ? bottom.center.dy : top.center.dy + h * 0.08;
      path.lineTo(x, y);
    }
    canvas.drawPath(path, cord);
  }

  @override
  bool shouldRepaint(_DrumPainter old) => old.loud != loud;
}
