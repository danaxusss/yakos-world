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
import '../../widgets/big_round_button.dart';
import '../../widgets/friend_game_bar.dart';
import 'feed_camel.dart';

/// "Feed Jamal" on Number Beach: Jamal the camel asks for a number of dates;
/// each tap drops one into his bowl and counts it aloud.
class FeedCamelScreen extends StatefulWidget {
  const FeedCamelScreen({super.key, this.random, this.rounds = 5});

  final Random? random;
  final int rounds;

  @override
  State<FeedCamelScreen> createState() => _FeedCamelScreenState();
}

class _FeedCamelScreenState extends State<FeedCamelScreen> {
  FeedCamelSession? _session;
  String _sessionId = '';
  FriendReaction _reaction = FriendReaction.hello;
  bool _celebrating = false;
  int _bowlWobble = 0;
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
    _sessionId = DateTime.now().microsecondsSinceEpoch.toString();
    _session = FeedCamelSession(
      band: _services.settings.ageBand,
      totalRounds: widget.rounds,
      random: widget.random,
    );
    _celebrating = false;
    _reaction = _reaction.next(YakoMotion.wave);
    // Speak once the first frame is up, so the locale is ready.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _ask();
    });
  }

  void _say(String text, List<String> clips) =>
      _services.voice.say(Utterance(text, clips: clips), language: _lang);

  String _ui(String key) => 'assets/audio/$_lang/ui/$key.mp3';
  String _number(int n) => 'assets/audio/$_lang/numbers/$n.mp3';

  void _ask() {
    final session = _session;
    if (session == null || _celebrating) return;
    final l10n = AppLocalizations.of(context);
    _say(l10n.gamesAFeedCamelInstruction(session.target), [
      _ui('gamesAFeedCamelInstruction'),
      _number(session.target),
    ]);
  }

  void _react(YakoMotion motion) => _reaction = _reaction.next(motion);

  void _add() {
    final session = _session!;
    switch (session.add()) {
      case FeedOutcome.added:
        _services.sounds.play(Sfx.tap);
        _say('${session.inBowl}', [_number(session.inBowl)]);
        setState(() => _react(YakoMotion.giggle));
      case FeedOutcome.fed:
        _fed();
      case FeedOutcome.empty:
        // The tray is empty: Jamal nods to show the bowl.
        _services.sounds.play(Sfx.tap);
        setState(() {
          _bowlWobble++;
          _react(YakoMotion.encourage);
        });
      default:
        break;
    }
  }

  void _takeBack() {
    final session = _session!;
    if (session.takeBack() != FeedOutcome.removed) return;
    _services.sounds.play(Sfx.whoosh);
    _say('${session.inBowl}', [_number(session.inBowl)]);
    setState(() {});
  }

  void _give() {
    final session = _session!;
    final l10n = AppLocalizations.of(context);
    switch (session.give()) {
      case FeedOutcome.fed:
        _fed();
      case FeedOutcome.tooFew:
        _services.sounds.play(Sfx.tryAgain);
        _say(l10n.gamesAFeedCamelMore, [_ui('gamesAFeedCamelMore')]);
        setState(() {
          _bowlWobble++;
          _react(YakoMotion.encourage);
        });
      case FeedOutcome.tooMany:
        _services.sounds.play(Sfx.tryAgain);
        _say(l10n.gamesAFeedCamelLess, [_ui('gamesAFeedCamelLess')]);
        setState(() {
          _bowlWobble++;
          _react(YakoMotion.think);
        });
      default:
        break;
    }
  }

  void _fed() {
    final session = _session!;
    final l10n = AppLocalizations.of(context);
    _services.sounds.play(Sfx.correct);
    unawaited(
      _services.db.recordAttempt(
        profileId: _profileId,
        skillId: 'math.give.${session.target}',
        sessionId: _sessionId,
        correct: session.firstTry,
      ),
    );
    _say('${session.target}! ${l10n.gamesAFeedCamelYum}', [
      _number(session.target),
      _ui('gamesAFeedCamelYum'),
    ]);
    setState(() => _react(YakoMotion.celebrate));
    _next = Timer(const Duration(milliseconds: 2400), _advance);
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
    _ask();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final session = _session!;
    return Scaffold(
      backgroundColor: const Color(0xFFF6E7C8),
      body: SafeArea(
        child: Column(
          children: [
            FriendGameBar(
              friend: Friend.jamal,
              reaction: _reaction,
              friendHeight: 150,
              onRepeat: _celebrating ? null : _ask,
            ),
            if (_celebrating)
              Expanded(
                child: PlayAgainButton(onPressed: () => setState(_start)),
              )
            else ...[
              Expanded(
                flex: 3,
                child: Row(
                  children: [
                    const SizedBox(width: 16),
                    _NumberSign(number: session.target, onTap: _ask),
                    Expanded(
                      child: _Bowl(
                        key: ValueKey('bowl${session.roundIndex}'),
                        count: session.inBowl,
                        wobble: _bowlWobble,
                        full: session.isSolved,
                        onTapDate: session.autoFeed ? null : _takeBack,
                      ),
                    ),
                    if (!session.autoFeed)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: BigRoundButton(
                          icon: Icons.check_rounded,
                          label: l10n.gamesAGiveButton,
                          color: YakoColors.olive,
                          size: 110,
                          onPressed: _give,
                        ),
                      )
                    else
                      const SizedBox(width: 16),
                  ],
                ),
              ),
              Expanded(
                flex: 2,
                child: _Tray(
                  key: ValueKey('tray${session.roundIndex}'),
                  count: session.onTray,
                  onTap: _add,
                ),
              ),
            ],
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

/// The number Jamal asks for, on a little wooden sign.
class _NumberSign extends StatelessWidget {
  const _NumberSign({required this.number, required this.onTap});

  final int number;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xFFB07A4A),
    borderRadius: BorderRadius.circular(20),
    elevation: 3,
    child: InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        width: 110,
        height: 110,
        alignment: Alignment.center,
        child: Text(
          '$number',
          style: const TextStyle(
            fontFamily: 'Andika',
            fontSize: 64,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
      ),
    ),
  );
}

/// Jamal's bowl. Dates sit in rows of five, like a ten frame, so they are
/// easy to count. Tapping a date takes it back (from age 4).
class _Bowl extends StatefulWidget {
  const _Bowl({
    super.key,
    required this.count,
    required this.wobble,
    required this.full,
    this.onTapDate,
  });

  final int count;
  final int wobble;
  final bool full;
  final VoidCallback? onTapDate;

  @override
  State<_Bowl> createState() => _BowlState();
}

class _BowlState extends State<_Bowl> with SingleTickerProviderStateMixin {
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 400),
  );

  @override
  void didUpdateWidget(_Bowl old) {
    super.didUpdateWidget(old);
    if (widget.wobble != old.wobble) _shake.forward(from: 0);
  }

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _shake,
      builder: (context, child) => Transform.rotate(
        angle: sin(_shake.value * pi * 4) * 0.06 * (1 - _shake.value),
        child: child,
      ),
      child: AnimatedScale(
        scale: widget.full ? 1.1 : 1,
        duration: const Duration(milliseconds: 300),
        curve: Curves.elasticOut,
        child: CustomPaint(
          painter: const _BowlPainter(),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(40, 8, 40, 36),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: SizedBox(
                // Five dates a row, like a ten frame.
                width: 5 * 52,
                child: Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  children: [
                    for (var i = 0; i < widget.count; i++)
                      TweenAnimationBuilder<double>(
                        key: ValueKey(i),
                        tween: Tween(begin: 0, end: 1),
                        duration: const Duration(milliseconds: 400),
                        curve: Curves.elasticOut,
                        builder: (context, t, child) =>
                            Transform.scale(scale: t, child: child),
                        child: GestureDetector(
                          onTap: widget.onTapDate,
                          child: const SizedBox(
                            width: 48,
                            height: 48,
                            child: DateFruit(),
                          ),
                        ),
                      ),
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

class _BowlPainter extends CustomPainter {
  const _BowlPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final bowl = Path()
      ..moveTo(w * 0.04, h * 0.35)
      ..lineTo(w * 0.96, h * 0.35)
      ..quadraticBezierTo(w * 0.92, h, w * 0.5, h * 0.98)
      ..quadraticBezierTo(w * 0.08, h, w * 0.04, h * 0.35)
      ..close();
    canvas.drawPath(bowl, Paint()..color = const Color(0xFF2B7A9B));
    canvas.drawRRect(
      RRect.fromLTRBR(0, h * 0.3, w, h * 0.4, const Radius.circular(12)),
      Paint()..color = const Color(0xFF1F5F7A),
    );
  }

  @override
  bool shouldRepaint(_BowlPainter old) => false;
}

/// The dates on the tray, each a big tappable date.
class _Tray extends StatelessWidget {
  const _Tray({super.key, required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final label = AppLocalizations.of(context).gamesAFeedCamelTitle;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        color: const Color(0xFFE4CB98),
        borderRadius: BorderRadius.circular(32),
      ),
      child: Center(
        child: SingleChildScrollView(
          child: Wrap(
            alignment: WrapAlignment.center,
            children: [
              for (var i = 0; i < count; i++)
                Semantics(
                  button: true,
                  label: label,
                  child: InkResponse(
                    onTap: onTap,
                    radius: 48,
                    child: const Padding(
                      padding: EdgeInsets.all(6),
                      // Above the 72 px touch target for toddlers.
                      child: SizedBox(
                        width: 76,
                        height: 76,
                        child: DateFruit(),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Picture of a date for the camel game.
const String datePicture = 'assets/pictures/stories/date.png';

/// A date: the illustrated picture, with the code drawing as a fallback.
class DateFruit extends StatelessWidget {
  const DateFruit({super.key});

  @override
  Widget build(BuildContext context) => Image.asset(
    datePicture,
    fit: BoxFit.contain,
    excludeFromSemantics: true,
    errorBuilder: (_, _, _) =>
        const CustomPaint(painter: _DatePainter(), child: SizedBox.expand()),
  );
}

class _DatePainter extends CustomPainter {
  const _DatePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = min(size.width, size.height) / 2;
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(-0.5);
    final body = Rect.fromCenter(
      center: Offset.zero,
      width: r * 1.1,
      height: r * 1.8,
    );
    canvas.drawOval(body, Paint()..color = const Color(0xFF7B3F1D));
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(-r * 0.15, -r * 0.35),
        width: r * 0.25,
        height: r * 0.6,
      ),
      Paint()..color = const Color(0x66FFFFFF),
    );
    canvas.drawCircle(
      Offset(0, -r * 0.88),
      r * 0.1,
      Paint()..color = const Color(0xFFD9A441),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_DatePainter old) => false;
}
