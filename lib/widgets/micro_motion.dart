import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'motion_prefs.dart';

/// Small motions that make the app feel alive. Each lasts at most 600 ms and
/// is skipped when the platform asks for reduced motion.

/// Squishes its child a little while a finger is on it and springs back on
/// release. Does not take part in the gesture, so the child's own tap
/// handler still works.
class Squishy extends StatefulWidget {
  const Squishy({super.key, required this.child, this.depth = 0.1});

  final Widget child;

  /// How much smaller the child gets while pressed (0.1 = 10 %).
  final double depth;

  static const Duration pressTime = Duration(milliseconds: 90);
  static const Duration releaseTime = Duration(milliseconds: 260);

  @override
  State<Squishy> createState() => _SquishyState();
}

class _SquishyState extends State<Squishy> with SingleTickerProviderStateMixin {
  late final AnimationController _press = AnimationController(
    vsync: this,
    duration: Squishy.pressTime,
    reverseDuration: Squishy.releaseTime,
  );
  late final Animation<double> _scale =
      Tween<double>(begin: 1, end: 1 - widget.depth).animate(
        CurvedAnimation(
          parent: _press,
          curve: Curves.easeOut,
          reverseCurve: Curves.elasticIn,
        ),
      );

  @override
  void dispose() {
    _press.dispose();
    super.dispose();
  }

  void _down(PointerDownEvent _) {
    if (!reduceMotionOf(context)) _press.forward();
  }

  void _up(PointerEvent _) {
    if (_press.value > 0 || _press.isAnimating) _press.reverse();
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: _down,
    onPointerUp: _up,
    onPointerCancel: _up,
    child: ScaleTransition(scale: _scale, child: widget.child),
  );
}

/// Fades and pops its child in after [delay], for cards that arrive one
/// after the other. Shows the child at once when motion is reduced.
class PopIn extends StatefulWidget {
  const PopIn({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.duration = const Duration(milliseconds: 420),
  });

  final Widget child;
  final Duration delay;
  final Duration duration;

  /// Delay of item [index] in a list of [count] so the whole list arrives
  /// within [total].
  static Duration stagger(
    int index,
    int count, {
    Duration total = const Duration(milliseconds: 600),
    Duration each = const Duration(milliseconds: 420),
  }) {
    if (count <= 1) return Duration.zero;
    final room = (total - each).inMilliseconds;
    final step = min(70, room ~/ (count - 1));
    return Duration(milliseconds: step * index);
  }

  @override
  State<PopIn> createState() => _PopInState();
}

class _PopInState extends State<PopIn> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.delay + widget.duration,
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (reduceMotionOf(context)) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.delay + widget.duration;
    final start = total.inMicroseconds == 0
        ? 0.0
        : widget.delay.inMicroseconds / total.inMicroseconds;
    final curve = Interval(start, 1);
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final t = curve.transform(_controller.value);
        if (t >= 1) return child!;
        final scale = 0.6 + 0.4 * Curves.easeOutBack.transform(t);
        return Opacity(
          opacity: Curves.easeOut.transform(t).clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, 24 * (1 - t)),
            child: Transform.scale(scale: scale, child: child),
          ),
        );
      },
    );
  }
}

/// A burst of twinkling stars around its child, played each time [trigger]
/// changes (for example on a right answer). Nothing shows when motion is
/// reduced.
class SparkleBurst extends StatefulWidget {
  const SparkleBurst({super.key, required this.trigger, required this.child});

  /// Change this value to play the burst.
  final int trigger;
  final Widget child;

  static const Duration duration = Duration(milliseconds: 600);

  @override
  State<SparkleBurst> createState() => _SparkleBurstState();
}

class _SparkleBurstState extends State<SparkleBurst>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: SparkleBurst.duration,
  );

  @override
  void didUpdateWidget(SparkleBurst old) {
    super.didUpdateWidget(old);
    if (old.trigger != widget.trigger && !reduceMotionOf(context)) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final contrast = highContrastOf(context);
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        widget.child,
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                final t = _controller.value;
                if (t == 0 || t == 1) return const SizedBox.shrink();
                return CustomPaint(
                  painter: SparklePainter(
                    t,
                    seed: widget.trigger,
                    highContrast: contrast,
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

/// Stars flying out from the middle of the box and twinkling away.
class SparklePainter extends CustomPainter {
  SparklePainter(this.t, {this.seed = 0, this.highContrast = false});

  final double t;
  final int seed;
  final bool highContrast;

  static const int count = 10;

  @override
  void paint(Canvas canvas, Size size) {
    final random = Random(seed);
    final centre = size.center(Offset.zero);
    final reach = size.shortestSide * 0.6;
    final grow = Curves.easeOutCubic.transform(t);
    final fade = t < 0.6 ? 1.0 : (1 - t) / 0.4;
    final colors = highContrast
        ? const [Color(0xFFFFD000), Colors.white]
        : const [Color(0xFFFFD95A), Color(0xFFFFFFFF), Color(0xFFFF9EC4)];
    final outline = Paint()
      ..color = Colors.black.withValues(alpha: fade)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (var i = 0; i < count; i++) {
      final angle = i * 2 * pi / count + random.nextDouble() * 0.5;
      final distance = reach * (0.5 + random.nextDouble() * 0.5) * grow;
      final p = centre + Offset(cos(angle), sin(angle)) * distance;
      final r = (6 + random.nextDouble() * 8) * (1 - 0.5 * t);
      final path = starPath(p, r, r * 0.42, 4, t * 3);
      canvas.drawPath(
        path,
        Paint()..color = colors[i % colors.length].withValues(alpha: fade),
      );
      if (highContrast) canvas.drawPath(path, outline);
    }
  }

  @override
  bool shouldRepaint(SparklePainter old) => old.t != t || old.seed != seed;
}

/// A star with [points] points around [c].
Path starPath(Offset c, double outer, double inner, int points, double turn) {
  final path = Path();
  for (var k = 0; k < points * 2; k++) {
    final r = k.isEven ? outer : inner;
    final a = turn + k * pi / points - pi / 2;
    final p = c + Offset(cos(a), sin(a)) * r;
    if (k == 0) {
      path.moveTo(p.dx, p.dy);
    } else {
      path.lineTo(p.dx, p.dy);
    }
  }
  return path..close();
}
