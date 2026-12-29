import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../app/app_services.dart';
import '../../audio/sounds.dart';
import '../../audio/voice.dart';
import '../../characters/friends.dart';
import '../../content/numerals.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../rewards/celebration.dart';
import '../../widgets/friend_game_bar.dart';
import 'connect_dots.dart';
import '../../widgets/game_frame.dart';

/// Dot size per level: never below 72 px for the youngest players.
double dotSizeFor(DotsLevel level) => switch (level) {
  DotsLevel.easy => 76,
  DotsLevel.medium => 66,
  DotsLevel.hard => 58,
};

/// The box around all [dots].
Rect dotsBounds(List<Offset> dots) => dots.isEmpty
    ? const Rect.fromLTWH(0, 0, 1, 1)
    : dots
          .map((d) => Rect.fromPoints(d, d))
          .reduce((a, b) => a.expandToInclude(b));

/// Distance between the two nearest dots, on a board one unit wide.
double closestDots(List<Offset> dots) {
  var best = 1.0;
  for (var i = 0; i < dots.length; i++) {
    for (var j = i + 1; j < dots.length; j++) {
      best = min(best, (dots[i] - dots[j]).distance);
    }
  }
  return best;
}

const Color _lineColor = Color(0xFF7B3F1D);
const Color _dotColor = Color(0xFF2B7A9B);

/// "Connect the dots" on Number Beach: tap 1, 2, 3… in order and a hidden
/// picture appears (idea from GCompris "Click on the dots", written from
/// scratch). A wrong dot only wobbles; the next dot gently pulses.
class ConnectDotsScreen extends StatefulWidget {
  const ConnectDotsScreen({super.key, this.random, this.rounds = 3});

  final Random? random;
  final int rounds;

  @override
  State<ConnectDotsScreen> createState() => _ConnectDotsScreenState();
}

class _ConnectDotsScreenState extends State<ConnectDotsScreen> {
  DotsPack? _pack;
  DotsSession? _session;
  String _sessionId = '';
  FriendReaction _reaction = FriendReaction.hello;
  bool _celebrating = false;
  bool _loading = false;
  int _wobble = 0;
  int? _wobbling;
  Timer? _next;

  AppServices get _services => AppServices.of(context);
  String get _lang => Localizations.localeOf(context).languageCode;
  int? get _profileId => _services.settings.activeProfile?.id;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_pack == null && !_loading) {
      _loading = true;
      unawaited(
        DotsPack.load().then((pack) {
          if (!mounted) return;
          setState(() {
            _pack = pack;
            _start();
          });
        }),
      );
    }
  }

  @override
  void dispose() {
    _next?.cancel();
    super.dispose();
  }

  void _start() {
    _next?.cancel();
    _sessionId = DateTime.now().microsecondsSinceEpoch.toString();
    _session = DotsSession(
      pack: _pack!,
      band: _services.settings.ageBand,
      totalRounds: widget.rounds,
      random: widget.random,
    );
    _celebrating = false;
    _wobbling = null;
    _reaction = _reaction.next(YakoMotion.wave);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _ask();
    });
  }

  void _say(String text, List<String> clips) =>
      _services.voice.say(Utterance(text, clips: clips), language: _lang);

  String _ui(String key) => 'assets/audio/$_lang/ui/$key.mp3';

  void _ask() {
    if (_session == null || _celebrating) return;
    final l10n = AppLocalizations.of(context);
    _say(l10n.connectDotsInstruction, [_ui('connectDotsInstruction')]);
  }

  void _tap(int dot) {
    final session = _session!;
    switch (session.tap(dot)) {
      case DotOutcome.joined:
        _services.sounds.play(Sfx.tap);
        final n = session.joined;
        _say(formatNumber(n), ['assets/audio/$_lang/numbers/$n.mp3']);
        setState(() {
          _wobbling = null;
          _reaction = _reaction.next(YakoMotion.giggle);
        });
      case DotOutcome.finished:
        _drawn();
      case DotOutcome.notYet:
        // A soft wobble and a tap sound: never a failure.
        _services.sounds.play(Sfx.tap);
        setState(() {
          _wobbling = dot;
          _wobble++;
          _reaction = _reaction.next(YakoMotion.encourage);
        });
      case DotOutcome.ignored:
        _services.sounds.play(Sfx.tap);
    }
  }

  void _drawn() {
    final session = _session!;
    _services.sounds.play(Sfx.correct);
    unawaited(
      _services.db.recordAttempt(
        profileId: _profileId,
        skillId: 'math.count_order.${session.dots.length}',
        sessionId: _sessionId,
        correct: session.firstTry,
      ),
    );
    final picture = session.picture;
    _say(picture.saidIn(_lang), [picture.clip(_lang)]);
    setState(() {
      _wobbling = null;
      _reaction = _reaction.next(YakoMotion.celebrate);
    });
    _next = Timer(const Duration(milliseconds: 2800), _advance);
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
        _reaction = _reaction.next(YakoMotion.celebrate);
      });
      return;
    }
    session.next();
    setState(() {
      _wobbling = null;
      _reaction = _reaction.next(YakoMotion.idle);
    });
  }

  @override
  Widget build(BuildContext context) {
    final session = _session;
    final short = MediaQuery.sizeOf(context).height < 520;
    return Scaffold(
      backgroundColor: const Color(0xFFFBEFD5),
      body: SafeArea(
        child: GameFrame.friend(
          friendBar: FriendGameBar(
            friend: Friend.jamal,
            reaction: _reaction,
            friendHeight: short ? 72 : 120,
            onRepeat: _celebrating || session == null ? null : _ask,
          ),
          children: [
            Expanded(
              child: session == null
                  ? const Center(child: CircularProgressIndicator())
                  : _celebrating
                  ? PlayAgainButton(onPressed: () => setState(_start))
                  : Padding(
                      padding: const EdgeInsets.all(8),
                      child: DotsBoard(
                        key: ValueKey('board${session.roundIndex}'),
                        session: session,
                        wobbleDot: _wobbling,
                        wobble: _wobble,
                        onDot: _tap,
                        onEmpty: () => _services.sounds.play(Sfx.tap),
                      ),
                    ),
            ),
            if (session != null)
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

/// The square drawing board: lines between joined dots, the dots on top,
/// and the coloured picture once every dot is joined. Taps go to the
/// nearest dot in reach, the next dot first; dragging a finger over the
/// next dot joins it too.
class DotsBoard extends StatelessWidget {
  const DotsBoard({
    super.key,
    required this.session,
    required this.wobbleDot,
    required this.wobble,
    required this.onDot,
    required this.onEmpty,
  });

  final DotsSession session;
  final int? wobbleDot;
  final int wobble;
  final ValueChanged<int> onDot;
  final VoidCallback onEmpty;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final dots = session.dots;
    return LayoutBuilder(
      builder: (context, c) {
        // The picture fills the board, whatever its shape.
        final box = dotsBounds(dots);
        double spanFor(double dot) => max(
          1,
          min(
            (c.maxWidth - dot) / max(box.width, 0.1),
            (c.maxHeight - dot) / max(box.height, 0.1),
          ),
        );
        // On a small board, dots shrink until neighbours hardly overlap.
        final full = dotSizeFor(session.level);
        final dotSize = min(
          full,
          max(32.0, closestDots(dots) * spanFor(full) * 1.05),
        );
        final inset = dotSize / 2;
        final span = spanFor(dotSize);
        Offset toBoard(Offset p) =>
            (p - box.topLeft) * span + Offset(inset, inset);
        Offset fromBoard(Offset p) =>
            (p - Offset(inset, inset)) / span + box.topLeft;
        // A touch counts within a dot's reach, a little beyond its edge.
        final reach = max(dotSize * 0.6, 30) / span;

        void touch(Offset local, {required bool dragging}) {
          final dot = session.dotAt(fromBoard(local), reach);
          if (dragging) {
            if (dot != null && dot == session.nextDot) onDot(dot);
          } else if (dot == null) {
            onEmpty();
          } else {
            onDot(dot);
          }
        }

        final points = [for (final p in dots) toBoard(p)];
        return Center(
          child: SizedBox(
            width: box.width * span + dotSize,
            height: box.height * span + dotSize,
            child: GestureDetector(
              key: const ValueKey('dotsBoard'),
              behavior: HitTestBehavior.opaque,
              onTapUp: (d) => touch(d.localPosition, dragging: false),
              onPanStart: (d) => touch(d.localPosition, dragging: true),
              onPanUpdate: (d) => touch(d.localPosition, dragging: true),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: session.isDrawn ? 1 : 0),
                      duration: const Duration(milliseconds: 700),
                      builder: (context, fill, _) => CustomPaint(
                        painter: DotsPainter(
                          points: points,
                          joined: session.joined,
                          fill: fill,
                          color: session.picture.color,
                        ),
                      ),
                    ),
                  ),
                  for (var i = 0; i < dots.length; i++)
                    Positioned(
                      left: points[i].dx - dotSize / 2,
                      top: points[i].dy - dotSize / 2,
                      width: dotSize,
                      height: dotSize,
                      child: Semantics(
                        button: true,
                        label: l10n.connectDotsDot(formatNumber(i + 1)),
                        onTap: () => onDot(i),
                        child: _Dot(
                          key: ValueKey('dot$i'),
                          number: i + 1,
                          size: dotSize,
                          done: i < session.joined,
                          isNext: i == session.nextDot,
                          wobble: wobbleDot == i ? wobble : 0,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Lines between the joined dots; the closed, coloured shape at the end.
class DotsPainter extends CustomPainter {
  const DotsPainter({
    required this.points,
    required this.joined,
    required this.fill,
    required this.color,
  });

  final List<Offset> points;
  final int joined;

  /// 0..1: how far the finished shape has filled with [color].
  final double fill;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    final drawn = joined >= points.length;
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < min(joined, points.length); i++) {
      path.lineTo(points[i].dx, points[i].dy);
    }
    if (drawn) {
      path.close();
      if (fill > 0) {
        canvas.drawPath(
          path,
          Paint()
            ..color = color.withValues(alpha: fill)
            ..style = PaintingStyle.fill,
        );
      }
    }
    if (joined >= 2) {
      canvas.drawPath(
        path,
        Paint()
          ..color = _lineColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 7
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }

  @override
  bool shouldRepaint(DotsPainter old) =>
      old.joined != joined ||
      old.fill != fill ||
      old.color != color ||
      old.points != points;
}

/// One numbered dot. The next one breathes gently; a wrong one wobbles.
class _Dot extends StatefulWidget {
  const _Dot({
    super.key,
    required this.number,
    required this.size,
    required this.done,
    required this.isNext,
    required this.wobble,
  });

  final int number;
  final double size;
  final bool done;
  final bool isNext;
  final int wobble;

  @override
  State<_Dot> createState() => _DotState();
}

class _DotState extends State<_Dot> with TickerProviderStateMixin {
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 450),
  );
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void initState() {
    super.initState();
    _syncPulse();
  }

  @override
  void didUpdateWidget(_Dot old) {
    super.didUpdateWidget(old);
    if (widget.wobble != old.wobble && widget.wobble != 0) {
      _shake.forward(from: 0);
    }
    if (widget.isNext != old.isNext) _syncPulse();
  }

  void _syncPulse() {
    if (widget.isNext) {
      unawaited(_pulse.repeat(reverse: true));
    } else {
      _pulse
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _shake.dispose();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final inner = widget.size * 0.78;
    return AnimatedBuilder(
      animation: Listenable.merge([_shake, _pulse]),
      builder: (context, child) => Transform.rotate(
        angle: sin(_shake.value * pi * 4) * 0.25 * (1 - _shake.value),
        child: Transform.scale(scale: 1 + 0.12 * _pulse.value, child: child),
      ),
      child: Center(
        child: Container(
          width: inner,
          height: inner,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: widget.done
                ? _lineColor
                : widget.isNext
                ? const Color(0xFFF2B705)
                : Colors.white,
            border: Border.all(
              color: widget.done ? _lineColor : _dotColor,
              width: 4,
            ),
          ),
          child: Text(
            formatNumber(widget.number),
            style: TextStyle(
              fontFamily: 'Andika',
              fontSize: inner * 0.45,
              fontWeight: FontWeight.w700,
              color: widget.done ? Colors.white : _lineColor,
            ),
          ),
        ),
      ),
    );
  }
}
