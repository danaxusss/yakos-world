import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../widgets/big_round_button.dart';
import '../../widgets/prop_picture.dart';
import '../../content/numerals.dart';

/// Shell colours, each with its illustrated scallop in
/// `assets/pictures/props/`.
const List<(Color, String)> _shells = [
  (Color(0xFFE07A5F), 'shell_pink'),
  (Color(0xFFD9A441), 'shell_yellow'),
  (Color(0xFF3F8FC4), 'shell_blue'),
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
    this.sizeLike,
  }) : assert(rollAway >= 0 && rollAway <= count);

  final int count;

  /// Draw shells as big as in a group of this many, so two groups side by
  /// side share one shell size. Defaults to [count].
  final int? sizeLike;
  final int colorOffset;
  final int rollAway;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final rows = shellRows(count);
        final grid = shellRows(max(count, sizeLike ?? count));
        // 3 shells lie in one row but 4 in two rows of 2: room for both.
        final columns = max(grid.fold(0, max), rows.fold(0, max));
        const gap = 0.15;
        final size = min(
          c.maxWidth / max(columns + gap * (columns - 1), 1),
          c.maxHeight / max(grid.length + gap * (grid.length - 1), 1),
        ).clamp(0.0, 180.0);
        var i = 0;
        Widget shell() {
          final index = i++;
          return _maybeRolling(
            rolls: index >= count - rollAway,
            size: size,
            child: SizedBox.square(
              dimension: size,
              child: Shell.of(_shells[(index + colorOffset) % _shells.length]),
            ),
          );
        }

        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (r, inRow) in rows.indexed) ...[
                if (r > 0) SizedBox(height: size * gap),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var k = 0; k < inRow; k++) ...[
                      if (k > 0) SizedBox(width: size * gap),
                      shell(),
                    ],
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// How many shells go in each row of a group of [count]: balanced rows of
/// at most five, the longer rows first, never a lone shell under a full row
/// (5 is 3 + 2, 4 is 2 + 2, 9 is 5 + 4).
List<int> shellRows(int count) {
  if (count <= 0) return const [];
  if (count <= 3) return [count];
  final rowCount = count == 4 ? 2 : (count / 5).ceil().clamp(2, count);
  final base = count ~/ rowCount;
  final extra = count % rowCount;
  return [for (var r = 0; r < rowCount; r++) base + (r < extra ? 1 : 0)];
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
            // One shell size for both groups: size is no hint.
            Expanded(
              child: ShellGroup(count: a, sizeLike: max(a, b)),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 12),
              child: Icon(Icons.add_rounded, size: 72, color: YakoColors.ink),
            ),
            Expanded(
              child: ShellGroup(count: b, colorOffset: 2, sizeLike: max(a, b)),
            ),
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
          padding: const EdgeInsets.all(8),
          // Cards keep their 4:5 shape and grow as tall as the panel allows,
          // so the digits stay big on a phone held sideways.
          child: LayoutBuilder(
            builder: (context, c) {
              final cards = numbers.length + 1;
              final width = min(c.maxWidth / cards, c.maxHeight * 0.8);
              return Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (final n in numbers)
                    _Card(label: formatNumber(n), width: width),
                  _Card(label: '?', missing: true, width: width),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.label, required this.width, this.missing = false});

  final String label;
  final double width;
  final bool missing;

  @override
  Widget build(BuildContext context) {
    final gap = width * 0.06;
    return Padding(
      padding: EdgeInsets.all(gap),
      child: SizedBox(
        width: width - 2 * gap,
        height: (width - 2 * gap) / 0.8,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: missing ? const Color(0x33FFFFFF) : Colors.white,
            borderRadius: BorderRadius.circular(width * 0.18),
            border: Border.all(
              color: missing ? YakoColors.terracotta : YakoColors.sea,
              width: max(2, width * 0.03),
            ),
          ),
          child: Padding(
            padding: EdgeInsets.all(width * 0.12),
            // One font size for every card; only long numbers shrink.
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                style: TextStyle(
                  fontSize: width * 0.55,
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
              // A conch to hold to the ear; a painted shell with an ear if
              // the picture is missing.
              child: Image.asset(
                propPath('conch'),
                fit: BoxFit.contain,
                filterQuality: FilterQuality.medium,
                excludeFromSemantics: true,
                errorBuilder: (_, _, _) => Stack(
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
      ),
    );
  }
}

/// A scallop shell: its picture when [asset] is given, else drawn as a fan
/// with ridges (also when the picture is missing).
class Shell extends StatelessWidget {
  const Shell({super.key, required this.color, this.asset});

  Shell.of((Color, String) shell, {Key? key})
    : this(key: key, color: shell.$1, asset: propPath(shell.$2));

  final Color color;
  final String? asset;

  @override
  Widget build(BuildContext context) {
    final path = asset;
    if (path == null) {
      return CustomPaint(
        painter: _ShellPainter(color),
        child: const SizedBox.expand(),
      );
    }
    return PropPicture(asset: path, fallback: _ShellPainter(color));
  }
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
