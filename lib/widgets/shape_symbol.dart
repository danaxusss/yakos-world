import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../activities/spot_difference/spot_difference.dart';

/// A filled shape with a dark outline, drawn with code. The outline keeps
/// light colours (yellow) visible on white.
class ShapeSymbol extends StatelessWidget {
  const ShapeSymbol({super.key, required this.shape, required this.color});

  final SpotShape shape;
  final Color color;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _ShapePainter(shape, color),
    child: const SizedBox.expand(),
  );
}

class _ShapePainter extends CustomPainter {
  const _ShapePainter(this.shape, this.color);

  final SpotShape shape;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = min(size.width, size.height) * 0.86;
    final r = Rect.fromCenter(
      center: size.center(Offset.zero),
      width: s,
      height: s,
    );
    final path = switch (shape) {
      SpotShape.circle => Path()..addOval(r),
      SpotShape.square =>
        Path()..addRRect(
          RRect.fromRectAndRadius(
            r.deflate(s * 0.06),
            Radius.circular(s * 0.1),
          ),
        ),
      SpotShape.triangle =>
        Path()
          ..moveTo(r.center.dx, r.top)
          ..lineTo(r.right, r.bottom - s * 0.05)
          ..lineTo(r.left, r.bottom - s * 0.05)
          ..close(),
      SpotShape.diamond =>
        Path()
          ..moveTo(r.center.dx, r.top)
          ..lineTo(r.right, r.center.dy)
          ..lineTo(r.center.dx, r.bottom)
          ..lineTo(r.left, r.center.dy)
          ..close(),
    };
    canvas.drawPath(path, Paint()..color = color);
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0x99000000)
        ..style = PaintingStyle.stroke
        ..strokeWidth = max(2, s * 0.05)
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_ShapePainter old) =>
      old.shape != shape || old.color != color;
}

/// Wobbles its child softly each time [trigger] changes to a new non-zero
/// value: a gentle "not
/// this one", never a buzzer.
class Wobble extends StatefulWidget {
  const Wobble({super.key, required this.trigger, required this.child});

  final int trigger;
  final Widget child;

  @override
  State<Wobble> createState() => _WobbleState();
}

class _WobbleState extends State<Wobble> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 450),
  );

  @override
  void didUpdateWidget(Wobble old) {
    super.didUpdateWidget(old);
    if (widget.trigger != 0 && old.trigger != widget.trigger) {
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (context, child) => Transform.rotate(
      angle: sin(_c.value * pi * 4) * 0.12 * (1 - _c.value),
      child: child,
    ),
    child: widget.child,
  );
}
