import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../widgets/micro_motion.dart' show starPath;

/// Particle effects for the end-of-game celebration, all drawn in code so
/// they cost no assets. Each painter takes the celebration's progress `t`
/// (0 to 1) and draws a few dozen shapes at most, cheap enough for the web
/// and low-end phones.

/// Which effect a celebration plays.
enum CelebrationStyle { confetti, starBurst, balloons, fireworks }

/// Bright party colours.
const List<Color> partyColors = [
  Color(0xFFD64541),
  Color(0xFFE8B931),
  Color(0xFF2B9BC4),
  Color(0xFF5DBB63),
  Color(0xFFE85D8A),
  Color(0xFF8E6BC7),
];

/// Fewer, stronger colours for high contrast.
const List<Color> highContrastPartyColors = [
  Color(0xFFFFD000),
  Color(0xFF00E5FF),
  Color(0xFFFF4FA0),
  Colors.white,
];

Paint _outline(double alpha) => Paint()
  ..color = Colors.black.withValues(alpha: alpha)
  ..style = PaintingStyle.stroke
  ..strokeWidth = 2.5;

/// Stars shooting out from behind the sticker, spinning and fading.
class StarBurstPainter extends CustomPainter {
  StarBurstPainter(this.t, {this.seed = 0, this.highContrast = false});

  final double t;
  final int seed;
  final bool highContrast;

  static const int count = 26;

  @override
  void paint(Canvas canvas, Size size) {
    final random = Random(seed);
    final colors = highContrast ? highContrastPartyColors : partyColors;
    final centre = Offset(size.width / 2, size.height * 0.48);
    final reach = size.longestSide * 0.55;
    for (var i = 0; i < count; i++) {
      // Two waves of stars, the second a little later.
      final wave = i.isEven ? 0.0 : 0.18;
      final p = ((t - wave) / 0.7).clamp(0.0, 1.0);
      if (p <= 0 || p >= 1) continue;
      final angle = i * 2 * pi / count + random.nextDouble() * 0.3;
      final speed = 0.55 + random.nextDouble() * 0.45;
      final d = reach * speed * Curves.easeOutCubic.transform(p);
      final at = centre + Offset(cos(angle), sin(angle)) * d;
      final alpha = (p < 0.7 ? 1.0 : (1 - p) / 0.3).clamp(0.0, 1.0);
      final r = 9 + random.nextDouble() * 12;
      final path = starPath(at, r, r * 0.45, 5, p * 4 + i);
      canvas.drawPath(
        path,
        Paint()..color = colors[i % colors.length].withValues(alpha: alpha),
      );
      if (highContrast) canvas.drawPath(path, _outline(alpha));
    }
    // A soft ring of light at the start.
    if (t < 0.35) {
      final q = t / 0.35;
      canvas.drawCircle(
        centre,
        reach * 0.5 * q,
        Paint()
          ..color = Colors.white.withValues(alpha: (1 - q) * 0.6)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 10 * (1 - q) + 1,
      );
    }
  }

  @override
  bool shouldRepaint(StarBurstPainter old) => old.t != t;
}

/// Balloons floating up from the bottom, swaying on their strings.
class BalloonsPainter extends CustomPainter {
  BalloonsPainter(this.t, {this.seed = 0, this.highContrast = false});

  final double t;
  final int seed;
  final bool highContrast;

  static const int count = 14;

  @override
  void paint(Canvas canvas, Size size) {
    final random = Random(seed);
    final colors = highContrast ? highContrastPartyColors : partyColors;
    final string = Paint()
      ..color = highContrast ? Colors.white : const Color(0xCCFFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (var i = 0; i < count; i++) {
      final x0 = (i + 0.5) / count + (random.nextDouble() - 0.5) * 0.06;
      final delay = random.nextDouble() * 0.25;
      final speed = 1.1 + random.nextDouble() * 0.5;
      final r = 22 + random.nextDouble() * 16;
      final p = ((t - delay) * speed).clamp(0.0, 1.0);
      if (p <= 0) continue;
      final sway = sin(p * pi * 3 + i) * 14;
      final x = x0 * size.width + sway;
      final y = size.height + r * 2 - p * (size.height + r * 5);
      final body = Rect.fromCenter(
        center: Offset(x, y),
        width: r * 1.7,
        height: r * 2,
      );
      final color = colors[i % colors.length];
      // String first, so it hangs from under the knot.
      final knot = Offset(x, y + r);
      canvas.drawPath(
        Path()
          ..moveTo(knot.dx, knot.dy)
          ..quadraticBezierTo(
            knot.dx - sway * 0.6,
            knot.dy + r * 1.2,
            knot.dx,
            knot.dy + r * 2.4,
          ),
        string,
      );
      canvas
        ..drawOval(body, Paint()..color = color)
        ..drawPath(
          Path()
            ..moveTo(knot.dx - 4, knot.dy + 5)
            ..lineTo(knot.dx + 4, knot.dy + 5)
            ..lineTo(knot.dx, knot.dy - 1)
            ..close(),
          Paint()..color = color,
        );
      if (highContrast) {
        canvas.drawOval(body, _outline(1));
      } else {
        // A shine.
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(x - r * 0.35, y - r * 0.45),
            width: r * 0.35,
            height: r * 0.55,
          ),
          Paint()..color = const Color(0x88FFFFFF),
        );
      }
    }
  }

  @override
  bool shouldRepaint(BalloonsPainter old) => old.t != t;
}

/// Fireworks: rockets climb and burst into rings of falling sparks.
class FireworksPainter extends CustomPainter {
  FireworksPainter(this.t, {this.seed = 0, this.highContrast = false});

  final double t;
  final int seed;
  final bool highContrast;

  static const int rockets = 4;
  static const int sparks = 26;

  @override
  void paint(Canvas canvas, Size size) {
    final random = Random(seed);
    final colors = highContrast ? highContrastPartyColors : partyColors;
    for (var k = 0; k < rockets; k++) {
      final start = k * 0.16;
      final burst = Offset(
        size.width * (0.18 + random.nextDouble() * 0.64),
        size.height * (0.15 + random.nextDouble() * 0.3),
      );
      final color = colors[k % colors.length];
      final p = (t - start) / 0.62;
      if (p <= 0 || p >= 1) continue;
      const climb = 0.22;
      if (p < climb) {
        // The rocket's glowing trail.
        final q = Curves.easeOut.transform(p / climb);
        final from = Offset(burst.dx, size.height);
        final head = Offset.lerp(from, burst, q)!;
        final tail = Offset.lerp(from, burst, max(0, q - 0.15))!;
        canvas.drawLine(
          tail,
          head,
          Paint()
            ..color = color
            ..strokeWidth = 4
            ..strokeCap = StrokeCap.round,
        );
        continue;
      }
      final q = (p - climb) / (1 - climb);
      final spread =
          size.shortestSide * 0.22 * Curves.easeOutCubic.transform(q);
      final fall = 60 * q * q;
      final alpha = (1 - q).clamp(0.0, 1.0);
      final paint = Paint()..color = color.withValues(alpha: alpha);
      final dark = _outline(alpha);
      final trail = Paint()
        ..color = color.withValues(alpha: alpha * 0.55)
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < sparks; i++) {
        final a = i * 2 * pi / sparks + (i.isEven ? 0 : 0.08);
        // Two rings: the inner one slower and smaller, so it reads as a
        // burst rather than a dotted circle.
        final ring = i.isEven ? 1.0 : 0.62;
        final dir = Offset(cos(a), sin(a));
        final at = burst + dir * spread * ring + Offset(0, fall);
        final r = (i.isEven ? 8 : 5) * (1 - q * 0.5);
        canvas.drawLine(
          burst + dir * spread * ring * 0.55 + Offset(0, fall * 0.5),
          at,
          trail..strokeWidth = r * 0.9,
        );
        canvas.drawCircle(at, r, paint);
        if (highContrast) canvas.drawCircle(at, r, dark);
      }
      // A bright flash where it bursts.
      if (q < 0.25) {
        canvas.drawCircle(
          burst,
          24 * (1 - q / 0.25),
          Paint()..color = Colors.white.withValues(alpha: 0.8 * (1 - q / 0.25)),
        );
      }
    }
  }

  @override
  bool shouldRepaint(FireworksPainter old) => old.t != t;
}
