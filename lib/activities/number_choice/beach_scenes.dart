import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../widgets/big_round_button.dart';

const List<Color> _shellColors = [
  Color(0xFFE07A5F),
  Color(0xFFD9A441),
  Color(0xFFC94F6D),
  Color(0xFF6B5CA5),
];

/// Wet sand behind every Number Beach picture.
class BeachBackdrop extends StatelessWidget {
  const BeachBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(32),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFF6E7C8), Color(0xFFE4CB98)],
          ),
        ),
        child: SizedBox.expand(child: child),
      ),
    );
  }
}

/// A group of [count] shells laid out in neat rows, so they are easy to count.
///
/// The last [rollAway] shells roll off towards the end of the line (left in
/// Arabic) and fade, for "take away".
class ShellGroup extends StatelessWidget {
  const ShellGroup({
    super.key,
    required this.count,
    this.colorOffset = 0,
    this.rollAway = 0,
  }) : assert(rollAway >= 0 && rollAway <= count);

  final int count;
  final int colorOffset;
  final int rollAway;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final columns = count <= 3 ? count : (count <= 6 ? 3 : 4);
        final rows = (count / max(columns, 1)).ceil();
        final size =
            min(
              c.maxWidth / max(columns, 1),
              c.maxHeight / max(rows, 1),
            ).clamp(24.0, 180.0) *
            0.85;
        return Center(
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: size * 0.15,
            runSpacing: size * 0.1,
            children: [
              for (var i = 0; i < count; i++)
                _maybeRolling(
                  rolls: i >= count - rollAway,
                  size: size,
                  child: SizedBox(
                    width: size,
                    height: size,
                    child: Shell(
                      color:
                          _shellColors[(i + colorOffset) % _shellColors.length],
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

Widget _maybeRolling({
  required bool rolls,
  required double size,
  required Widget child,
}) => rolls ? RollingAway(distance: size, child: child) : child;

/// A shell that waits a moment, then rolls away towards the end of the line
/// and fades, so the child sees it is taken away but can still count it.
class RollingAway extends StatelessWidget {
  const RollingAway({super.key, required this.distance, required this.child});

  final double distance;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final forward = Directionality.of(context) == TextDirection.ltr ? 1 : -1;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 1800),
      curve: const Interval(0.4, 1, curve: Curves.easeInOut),
      builder: (context, t, child) => Transform.translate(
        offset: Offset(forward * t * distance * 1.2, t * distance * 0.25),
        child: Transform.rotate(
          angle: forward * t * 2 * pi,
          child: Opacity(opacity: 1 - 0.7 * t, child: child),
        ),
      ),
      child: child,
    );
  }
}

/// Shells on the sand, then some of them roll away: "5 take away 2".
class ShellTakeAway extends StatelessWidget {
  const ShellTakeAway({super.key, required this.total, required this.taken});

  final int total;
  final int taken;

  @override
  Widget build(BuildContext context) {
    return BeachBackdrop(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: ShellGroup(count: total, rollAway: taken),
      ),
    );
  }
}

/// Two groups of shells with a plus between them: "2 + 3".
class ShellSum extends StatelessWidget {
  const ShellSum({super.key, required this.a, required this.b});

  final int a;
  final int b;

  @override
  Widget build(BuildContext context) {
    return BeachBackdrop(
      child: Padding(
        padding: const EdgeInsets.all(16),
        // Reads in the language's direction; numbers on the balloons stay
        // left to right as in school.
        child: Row(
          children: [
            Expanded(child: ShellGroup(count: a)),
            const Icon(Icons.add_rounded, size: 72, color: YakoColors.ink),
            Expanded(child: ShellGroup(count: b, colorOffset: 2)),
          ],
        ),
      ),
    );
  }
}

/// Number cards in a row with the last one missing: "1 2 3 ?". Numbers read
/// left to right in every language, as in Moroccan schools.
class NumberTrack extends StatelessWidget {
  const NumberTrack({super.key, required this.numbers});

  final List<int> numbers;

  @override
  Widget build(BuildContext context) {
    return BeachBackdrop(
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              for (final n in numbers) Expanded(child: _Card(label: '$n')),
              const Expanded(child: _Card(label: '?', missing: true)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.label, this.missing = false});

  final String label;
  final bool missing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(8),
      child: AspectRatio(
        aspectRatio: 0.8,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: missing ? const Color(0x33FFFFFF) : Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: missing ? YakoColors.terracotta : YakoColors.sea,
              width: 4,
            ),
          ),
          child: FittedBox(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                label,
                style: TextStyle(
                  fontFamily: 'Andika',
                  fontWeight: FontWeight.w700,
                  color: missing ? YakoColors.terracotta : YakoColors.ink,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A big shell to hold to the ear: tapping it says the number again.
class ListenShell extends StatelessWidget {
  const ListenShell({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return BeachBackdrop(
      child: Center(
        child: Semantics(
          button: true,
          label: label,
          child: GestureDetector(
            onTap: onTap,
            child: SizedBox.square(
              dimension: max(minTouchTarget * 2, 160),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  const Shell(color: Color(0xFFE07A5F)),
                  Icon(
                    Icons.hearing_rounded,
                    size: 64,
                    color: YakoColors.ink.withValues(alpha: 0.7),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A scallop shell drawn as a fan with ridges.
class Shell extends StatelessWidget {
  const Shell({super.key, required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _ShellPainter(color),
    child: const SizedBox.expand(),
  );
}

class _ShellPainter extends CustomPainter {
  _ShellPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    // The fan is twice as wide as it is tall; centre it in the box.
    final r = min(w * 0.45, h * 0.8);
    final hinge = Offset(w / 2, h / 2 + r * 0.5);
    final fan = Path()..moveTo(hinge.dx, hinge.dy);
    const lobes = 5;
    for (var i = 0; i <= lobes; i++) {
      final angle = pi + pi * i / lobes;
      final p = hinge + Offset(cos(angle), sin(angle)) * r;
      if (i == 0) {
        fan.lineTo(p.dx, p.dy);
      } else {
        final mid = pi + pi * (i - 0.5) / lobes;
        final c = hinge + Offset(cos(mid), sin(mid)) * (r * 1.15);
        fan.quadraticBezierTo(c.dx, c.dy, p.dx, p.dy);
      }
    }
    fan.close();
    canvas.drawPath(fan, Paint()..color = color);
    canvas.drawPath(
      fan,
      Paint()
        ..color = YakoColors.ink.withValues(alpha: 0.4)
        ..style = PaintingStyle.stroke
        ..strokeWidth = max(1.5, r * 0.05)
        ..strokeJoin = StrokeJoin.round,
    );
    final ridge = Paint()
      ..color = YakoColors.ink.withValues(alpha: 0.25)
      ..strokeWidth = max(1.5, r * 0.04)
      ..strokeCap = StrokeCap.round;
    for (var i = 1; i < lobes; i++) {
      final angle = pi + pi * i / lobes;
      canvas.drawLine(
        hinge,
        hinge + Offset(cos(angle), sin(angle)) * (r * 0.92),
        ridge,
      );
    }
    canvas.drawRect(
      Rect.fromCenter(center: hinge, width: r * 0.45, height: r * 0.2),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(_ShellPainter old) => old.color != color;
}
