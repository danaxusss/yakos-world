import 'dart:math';

import 'package:flutter/rendering.dart';

import 'shapes_pack.dart';

/// The outline of [kind], filling a square of [size].
Path shapePath(ShapeKind kind, double size) {
  final s = size;
  final c = Offset(s / 2, s / 2);
  switch (kind) {
    case ShapeKind.circle:
      return Path()..addOval(Rect.fromCircle(center: c, radius: s * 0.42));
    case ShapeKind.square:
      return Path()..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: c, width: s * 0.76, height: s * 0.76),
          Radius.circular(s * 0.06),
        ),
      );
    case ShapeKind.rectangle:
      return Path()..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: c, width: s * 0.9, height: s * 0.5),
          Radius.circular(s * 0.05),
        ),
      );
    case ShapeKind.triangle:
      return Path()
        ..moveTo(s * 0.5, s * 0.1)
        ..lineTo(s * 0.92, s * 0.86)
        ..lineTo(s * 0.08, s * 0.86)
        ..close();
    case ShapeKind.star:
      final path = Path();
      for (var i = 0; i < 10; i++) {
        final r = i.isEven ? s * 0.46 : s * 0.19;
        final a = -pi / 2 + i * pi / 5;
        final p = c + Offset(cos(a) * r, sin(a) * r + s * 0.03);
        i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
      }
      return path..close();
    case ShapeKind.heart:
      return Path()
        ..moveTo(s * 0.5, s * 0.88)
        ..cubicTo(s * 0.1, s * 0.6, s * 0.02, s * 0.35, s * 0.2, s * 0.2)
        ..cubicTo(s * 0.34, s * 0.08, s * 0.47, s * 0.18, s * 0.5, s * 0.3)
        ..cubicTo(s * 0.53, s * 0.18, s * 0.66, s * 0.08, s * 0.8, s * 0.2)
        ..cubicTo(s * 0.98, s * 0.35, s * 0.9, s * 0.6, s * 0.5, s * 0.88)
        ..close();
  }
}

class ShapePainter extends CustomPainter {
  const ShapePainter(this.kind, this.color);

  final ShapeKind kind;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final side = min(size.width, size.height);
    canvas.translate((size.width - side) / 2, (size.height - side) / 2);
    final path = shapePath(kind, side);
    canvas.drawShadow(path, const Color(0x55000000), 4, false);
    canvas.drawPath(path, Paint()..color = color);
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFFFFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = side * 0.03,
    );
  }

  @override
  bool shouldRepaint(ShapePainter oldDelegate) =>
      oldDelegate.kind != kind || oldDelegate.color != color;
}
