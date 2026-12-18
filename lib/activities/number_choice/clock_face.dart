import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../widgets/prop_picture.dart';
import 'beach_scenes.dart';
import '../../content/numerals.dart';

/// The wooden clock face picture: where its dial's centre is and how big
/// its rim is, in the picture's pixels, so the hands turn about the middle.
const Size _facePicture = Size(495, 512);
const Offset _faceCentre = Offset(247, 249.5);
const double _faceRim = 246;

/// A big analogue clock on the sand. Its hands sweep from 12 o'clock to
/// [hour]:[minute] when the round starts, so the child sees them move.
class ClockScene extends StatelessWidget {
  const ClockScene({super.key, required this.hour, required this.minute});

  /// 1 to 12.
  final int hour;
  final int minute;

  @override
  Widget build(BuildContext context) {
    final minutes = (hour % 12) * 60 + minute;
    return BeachBackdrop(
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Center(
          child: AspectRatio(
            aspectRatio: 1,
            // Clocks turn the same way in every language.
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: ExcludeSemantics(
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: minutes.toDouble()),
                  duration: const Duration(milliseconds: 1400),
                  curve: Curves.easeInOutCubic,
                  builder: (context, m, face) => Stack(
                    fit: StackFit.expand,
                    children: [
                      face!,
                      CustomPaint(painter: ClockPainter(minutes: m)),
                    ],
                  ),
                  child: const _ClockFace(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The clock's wooden face with its twelve hour dots. Drawn in code if the
/// picture is missing.
class _ClockFace extends StatelessWidget {
  const _ClockFace();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final r = min(box.maxWidth, box.maxHeight) / 2;
        // The rim sits where the painted clock's rim would be.
        final scale = r * 0.96 / _faceRim;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: box.maxWidth / 2 - _faceCentre.dx * scale,
              top: box.maxHeight / 2 - _faceCentre.dy * scale,
              width: _facePicture.width * scale,
              height: _facePicture.height * scale,
              child: Image.asset(
                propPath('clock_face'),
                fit: BoxFit.fill,
                filterQuality: FilterQuality.medium,
                excludeFromSemantics: true,
                errorBuilder: (_, _, _) => CustomPaint(
                  painter: _ClockFacePainter(),
                  child: const SizedBox.expand(),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// The clock face drawn in code: a blue rim, white dial and minute ticks.
class _ClockFacePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // Painted in the picture's box, about the picture's dial centre.
    final c = Offset(
      size.width * _faceCentre.dx / _facePicture.width,
      size.height * _faceCentre.dy / _facePicture.height,
    );
    final r = size.width * _faceRim / _facePicture.width / 0.96;

    canvas.drawCircle(
      c + Offset(0, r * 0.04),
      r * 0.98,
      Paint()..color = YakoColors.ink.withValues(alpha: 0.15),
    );
    canvas.drawCircle(c, r * 0.96, Paint()..color = YakoColors.sea);
    canvas.drawCircle(c, r * 0.86, Paint()..color = Colors.white);

    // Minute ticks, longer at each hour.
    for (var i = 0; i < 60; i++) {
      final a = i / 60 * 2 * pi - pi / 2;
      final hourTick = i % 5 == 0;
      final dir = Offset(cos(a), sin(a));
      canvas.drawLine(
        c + dir * r * (hourTick ? 0.74 : 0.79),
        c + dir * r * 0.83,
        Paint()
          ..color = YakoColors.ink.withValues(alpha: hourTick ? 0.8 : 0.35)
          ..strokeWidth = r * (hourTick ? 0.025 : 0.012)
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_ClockFacePainter old) => false;
}

/// Paints the clock's numbers and its hands showing [minutes] after
/// 12 o'clock, on top of the face.
class ClockPainter extends CustomPainter {
  ClockPainter({required this.minutes});

  final double minutes;

  @override
  void paint(Canvas canvas, Size size) {
    final r = min(size.width, size.height) / 2;
    final c = Offset(size.width / 2, size.height / 2);

    // Numbers 1 to 12, Western digits as in Moroccan schools.
    for (var h = 1; h <= 12; h++) {
      final a = h / 12 * 2 * pi - pi / 2;
      final tp = TextPainter(
        text: TextSpan(
          text: formatNumber(h),
          style: TextStyle(
            fontFamily: 'Andika',
            fontWeight: FontWeight.w700,
            fontSize: r * 0.15,
            color: YakoColors.ink,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final p = c + Offset(cos(a), sin(a)) * r * 0.46;
      tp.paint(canvas, p - Offset(tp.width / 2, tp.height / 2));
      tp.dispose();
    }

    // Hour hand: short and thick; it moves on a little at half past.
    _hand(
      canvas,
      c,
      angle: (minutes / 720) * 2 * pi,
      length: r * 0.34,
      width: r * 0.09,
      color: YakoColors.terracotta,
    );
    // Minute hand: long and thin.
    _hand(
      canvas,
      c,
      angle: ((minutes % 60) / 60) * 2 * pi,
      length: r * 0.56,
      width: r * 0.05,
      color: YakoColors.ink,
    );
    canvas.drawCircle(c, r * 0.07, Paint()..color = YakoColors.ink);
    canvas.drawCircle(c, r * 0.03, Paint()..color = Colors.white);
  }

  void _hand(
    Canvas canvas,
    Offset c, {
    required double angle,
    required double length,
    required double width,
    required Color color,
  }) {
    final a = angle - pi / 2;
    canvas.drawLine(
      c - Offset(cos(a), sin(a)) * length * 0.15,
      c + Offset(cos(a), sin(a)) * length,
      Paint()
        ..color = color
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(ClockPainter old) => old.minutes != minutes;
}
