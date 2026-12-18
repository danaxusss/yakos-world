import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../widgets/prop_picture.dart';

/// Colours used in logic puzzles: few and clearly different.
enum PictureColor {
  red(Color(0xFFD64541)),
  blue(Color(0xFF2B7A9B)),
  yellow(Color(0xFFE8B931)),
  green(Color(0xFF5E9E3A));

  const PictureColor(this.color);
  final Color color;
}

enum PictureShape { circle, square, triangle, star, heart }

/// One simple picture in a logic puzzle: a shape with a colour and a size,
/// shown [count] times (for "which has more?").
@immutable
class Picture {
  const Picture({
    required this.shape,
    required this.color,
    this.scale = 1,
    this.count = 1,
    this.art,
    int? slots,
  }) : slots = slots ?? count,
       assert(scale > 0 && scale <= 1),
       assert(count >= 1);

  final PictureShape shape;
  final PictureColor color;

  /// Size relative to its card, from just above 0 to 1.
  final double scale;
  final int count;

  /// Items are drawn as small as in a group of this many, so groups being
  /// compared share one item size (one star is not drawn bigger than four).
  final int slots;

  /// An illustration drawn instead of the shape (a starfish for a star),
  /// with the shape as its fallback.
  final String? art;

  @override
  bool operator ==(Object other) =>
      other is Picture &&
      other.shape == shape &&
      other.color == color &&
      other.scale == scale &&
      other.count == count &&
      other.slots == slots &&
      other.art == art;

  @override
  int get hashCode => Object.hash(shape, color, scale, count, slots, art);

  @override
  String toString() => 'Picture(${shape.name}, ${color.name}, $scale, x$count)';
}

/// Draws a [Picture] filling its box (the shapes keep their proportions).
class PictureView extends StatelessWidget {
  const PictureView(this.picture, {super.key});

  final Picture picture;

  @override
  Widget build(BuildContext context) {
    if (picture.count == 1 && picture.slots <= 1) {
      return FractionallySizedBox(
        widthFactor: picture.scale,
        heightFactor: picture.scale,
        child: _Shape(picture),
      );
    }
    return LayoutBuilder(
      builder: (context, c) {
        final n = picture.count;
        final grid = max(n, picture.slots);
        final columns = sqrt(grid).ceil();
        final rows = (grid / columns).ceil();
        final cell = min(c.maxWidth / columns, c.maxHeight / rows) * 0.9;
        return Center(
          child: Wrap(
            alignment: WrapAlignment.center,
            runAlignment: WrapAlignment.center,
            children: [
              for (var i = 0; i < n; i++)
                SizedBox.square(
                  dimension: cell,
                  child: Padding(
                    padding: EdgeInsets.all(cell * 0.08),
                    child: _Shape(picture),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _Shape extends StatelessWidget {
  const _Shape(this.picture);

  final Picture picture;

  @override
  Widget build(BuildContext context) {
    final painter = _ShapePainter(picture.shape, picture.color.color);
    final art = picture.art;
    if (art != null) return PropPicture(asset: art, fallback: painter);
    return CustomPaint(painter: painter, child: const SizedBox.expand());
  }
}

class _ShapePainter extends CustomPainter {
  _ShapePainter(this.shape, this.color);

  final PictureShape shape;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final side = min(size.width, size.height);
    final box = Rect.fromCenter(
      center: size.center(Offset.zero),
      width: side,
      height: side,
    );
    final fill = Paint()..color = color;
    final outline = Paint()
      ..color = const Color(0x553D3227)
      ..style = PaintingStyle.stroke
      ..strokeWidth = max(1.5, side * 0.03)
      ..strokeJoin = StrokeJoin.round;
    final path = shapePath(shape, box);
    canvas.drawPath(path, fill);
    canvas.drawPath(path, outline);
  }

  @override
  bool shouldRepaint(_ShapePainter old) =>
      old.shape != shape || old.color != color;
}

/// The outline of [shape] inside the square [box].
Path shapePath(PictureShape shape, Rect box) {
  final b = box.deflate(box.width * 0.04);
  final c = b.center;
  final r = b.width / 2;
  switch (shape) {
    case PictureShape.circle:
      return Path()..addOval(b);
    case PictureShape.square:
      return Path()..addRRect(
        RRect.fromRectAndRadius(b.deflate(r * 0.1), Radius.circular(r * 0.15)),
      );
    case PictureShape.triangle:
      return Path()
        ..moveTo(c.dx, b.top + r * 0.1)
        ..lineTo(b.right, b.bottom - r * 0.15)
        ..lineTo(b.left, b.bottom - r * 0.15)
        ..close();
    case PictureShape.star:
      final path = Path();
      for (var i = 0; i < 10; i++) {
        final radius = i.isEven ? r : r * 0.45;
        final angle = -pi / 2 + i * pi / 5;
        final p = c + Offset(cos(angle), sin(angle)) * radius;
        i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
      }
      return path..close();
    case PictureShape.heart:
      final w = b.width;
      final h = b.height;
      final l = b.left;
      final t = b.top;
      return Path()
        ..moveTo(l + w / 2, t + h * 0.92)
        ..cubicTo(
          l - w * 0.1,
          t + h * 0.5,
          l + w * 0.1,
          t,
          l + w / 2,
          t + h * 0.28,
        )
        ..cubicTo(
          l + w * 0.9,
          t,
          l + w * 1.1,
          t + h * 0.5,
          l + w / 2,
          t + h * 0.92,
        )
        ..close();
  }
}
