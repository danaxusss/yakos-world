import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../characters/cast.dart';
import '../../characters/cast_scope.dart';

/// The feelings a [FeelingFace] can show; their names are the picture keys
/// in `assets/content/values/feelings.json`.
enum Feeling {
  happy(Color(0xFFF2C14E)),
  sad(Color(0xFF8FB8DE)),
  surprised(Color(0xFFF4A259)),
  sleepy(Color(0xFFB8A9D9)),
  proud(Color(0xFF9CCB86)),
  thinking(Color(0xFF8CCFC4));

  const Feeling(this.color);
  final Color color;

  static Feeling? byName(String name) {
    for (final f in values) {
      if (f.name == name) return f;
    }
    return null;
  }
}

/// Yako's face showing a [Feeling] on its own colour, so it is easy to read
/// for toddlers and clearly different from one feeling to the next.
class FeelingFace extends StatelessWidget {
  const FeelingFace(this.feeling, {super.key, this.size = 96});

  final Feeling feeling;
  final double size;

  @override
  Widget build(BuildContext context) {
    final face = _faceAlignment(
      CastScope.of(context).playing(GameCharacter.yako),
    );
    return SizedBox.square(
      dimension: size,
      child: DecoratedBox(
        decoration: BoxDecoration(shape: BoxShape.circle, color: feeling.color),
        child: ClipOval(
          child: Padding(
            padding: EdgeInsets.only(
              top: face == Alignment.topCenter ? size * 0.06 : 0,
            ),
            child: Image.asset(
              'assets/characters/yako/expression_${feeling.name}.png',
              fit: BoxFit.cover,
              alignment: face,
              filterQuality: FilterQuality.medium,
              excludeFromSemantics: true,
              errorBuilder: (_, _, _) =>
                  CustomPaint(painter: FeelingFacePainter(feeling)),
            ),
          ),
        ),
      ),
    );
  }
}

/// Where the face sits in a character's picture: Fati's hair bun and Jawhar's
/// long neck leave no room for eyes and mouth in a crop from the top.
Alignment _faceAlignment(GameCharacter who) => switch (who) {
  GameCharacter.fati => const Alignment(0, 0.4),
  GameCharacter.jawhar => Alignment.center,
  _ => Alignment.topCenter,
};

class FeelingFacePainter extends CustomPainter {
  FeelingFacePainter(this.feeling);

  final Feeling feeling;

  @override
  void paint(Canvas canvas, Size size) {
    final r = min(size.width, size.height) / 2;
    final c = size.center(Offset.zero);
    const ink = Color(0xFF3D3227);
    canvas.drawCircle(c, r * 0.96, Paint()..color = feeling.color);
    canvas.drawCircle(
      c,
      r * 0.96,
      Paint()
        ..color = const Color(0x553D3227)
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.05,
    );
    final fill = Paint()..color = ink;
    final line = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.09
      ..strokeCap = StrokeCap.round;
    final left = c + Offset(-r * 0.35, -r * 0.2);
    final right = c + Offset(r * 0.35, -r * 0.2);

    void arc(Offset centre, double w, double h, double start, double sweep) =>
        canvas.drawArc(
          Rect.fromCenter(center: centre, width: w, height: h),
          start,
          sweep,
          false,
          line,
        );

    switch (feeling) {
      case Feeling.happy:
        canvas.drawCircle(left, r * 0.1, fill);
        canvas.drawCircle(right, r * 0.1, fill);
        arc(c + Offset(0, r * 0.12), r * 1.0, r * 0.8, 0.15 * pi, 0.7 * pi);
      case Feeling.sad:
        canvas.drawCircle(left, r * 0.1, fill);
        canvas.drawCircle(right, r * 0.1, fill);
        arc(c + Offset(0, r * 0.62), r * 0.9, r * 0.6, 1.15 * pi, 0.7 * pi);
        // A tear.
        final tear = Path()
          ..moveTo(right.dx, right.dy + r * 0.15)
          ..quadraticBezierTo(
            right.dx + r * 0.14,
            right.dy + r * 0.38,
            right.dx,
            right.dy + r * 0.42,
          )
          ..quadraticBezierTo(
            right.dx - r * 0.14,
            right.dy + r * 0.38,
            right.dx,
            right.dy + r * 0.15,
          );
        canvas.drawPath(tear, Paint()..color = const Color(0xFF2B7A9B));
      case Feeling.surprised:
        for (final eye in [left, right]) {
          canvas.drawCircle(eye, r * 0.17, Paint()..color = Colors.white);
          canvas.drawCircle(eye, r * 0.09, fill);
          arc(eye + Offset(0, -r * 0.3), r * 0.35, r * 0.2, 1.1 * pi, 0.8 * pi);
        }
        canvas.drawOval(
          Rect.fromCenter(
            center: c + Offset(0, r * 0.4),
            width: r * 0.3,
            height: r * 0.4,
          ),
          fill,
        );
      case Feeling.sleepy:
        arc(left, r * 0.3, r * 0.2, 0, pi);
        arc(right, r * 0.3, r * 0.2, 0, pi);
        canvas.drawOval(
          Rect.fromCenter(
            center: c + Offset(0, r * 0.42),
            width: r * 0.22,
            height: r * 0.16,
          ),
          fill,
        );
        // A little "z".
        final z = Path()
          ..moveTo(c.dx + r * 0.45, c.dy - r * 0.75)
          ..lineTo(c.dx + r * 0.72, c.dy - r * 0.75)
          ..lineTo(c.dx + r * 0.45, c.dy - r * 0.5)
          ..lineTo(c.dx + r * 0.72, c.dy - r * 0.5);
        canvas.drawPath(z, line..strokeWidth = r * 0.07);
      case Feeling.proud:
        arc(left + Offset(0, r * 0.08), r * 0.3, r * 0.3, 1.1 * pi, 0.8 * pi);
        arc(right + Offset(0, r * 0.08), r * 0.3, r * 0.3, 1.1 * pi, 0.8 * pi);
        arc(c + Offset(0, r * 0.12), r * 1.0, r * 0.8, 0.15 * pi, 0.7 * pi);
        // Rosy cheeks.
        final cheek = Paint()..color = const Color(0x66D64541);
        canvas.drawCircle(c + Offset(-r * 0.6, r * 0.15), r * 0.12, cheek);
        canvas.drawCircle(c + Offset(r * 0.6, r * 0.15), r * 0.12, cheek);
      case Feeling.thinking:
        // Eyes looking up and to one side.
        canvas.drawCircle(left + Offset(r * 0.06, -r * 0.06), r * 0.1, fill);
        canvas.drawCircle(right + Offset(r * 0.06, -r * 0.06), r * 0.1, fill);
        arc(left + Offset(0, -r * 0.3), r * 0.35, r * 0.15, 1.1 * pi, 0.8 * pi);
        canvas.drawLine(
          c + Offset(-r * 0.25, r * 0.45),
          c + Offset(r * 0.25, r * 0.35),
          line,
        );
    }
  }

  @override
  bool shouldRepaint(FeelingFacePainter old) => old.feeling != feeling;
}
