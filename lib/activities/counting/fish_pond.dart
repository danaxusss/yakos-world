import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../widgets/prop_picture.dart';

/// Fish colours; each has its illustrated fish in [fishPictures].
const List<Color> fishPalette = [
  Color(0xFFE08A2E),
  Color(0xFF3F8FC4),
  Color(0xFF5E9E3A),
  Color(0xFF6B5CA5),
];

/// The fish picture in `assets/pictures/props/` for each [fishPalette]
/// colour, in the same order.
const List<String> fishPictures = [
  'fish_orange',
  'fish_blue',
  'fish_green',
  'fish_purple',
];

/// Height of a fish picture for its width.
const double fishAspect = 0.885;

/// The colour of each of [count] fish for a round with [seed]. Picked once
/// per round so the fish keep their colours while they swim.
List<Color> fishColorsFor(int count, int seed) {
  final random = Random(seed);
  return [
    for (var i = 0; i < count; i++)
      fishPalette[(i + random.nextInt(fishPalette.length)) %
          fishPalette.length],
  ];
}

/// A pond with [count] fish swimming gently, laid out so they are easy to
/// count (no overlap). Fish face the reading direction.
class FishPond extends StatefulWidget {
  const FishPond({super.key, required this.count, this.seed = 0});

  final int count;
  final int seed;

  @override
  State<FishPond> createState() => _FishPondState();
}

class _FishPondState extends State<FishPond>
    with SingleTickerProviderStateMixin {
  late final AnimationController _swim = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 2),
  )..repeat(reverse: true);

  late List<Color> _colors = fishColorsFor(widget.count, widget.seed);

  @override
  void didUpdateWidget(FishPond old) {
    super.didUpdateWidget(old);
    if (old.count != widget.count || old.seed != widget.seed) {
      _colors = fishColorsFor(widget.count, widget.seed);
    }
  }

  @override
  void dispose() {
    _swim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return ClipRRect(
      borderRadius: BorderRadius.circular(32),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF8ED1E6), Color(0xFF4FA6C4)],
          ),
        ),
        child: LayoutBuilder(
          builder: (context, c) {
            final n = widget.count;
            final columns = n <= 5 ? n : (n / 2).ceil();
            final rows = (n / columns).ceil();
            final cellW = c.maxWidth / max(columns, 1);
            final cellH = c.maxHeight / max(rows, 1);
            final fishW = min(
              cellW * 0.7,
              cellH * 0.75 / fishAspect,
            ).clamp(40.0, 160.0);
            return AnimatedBuilder(
              animation: _swim,
              builder: (context, _) => Stack(
                children: [
                  for (var i = 0; i < n; i++)
                    Positioned(
                      left:
                          cellW * (i % columns) +
                          (cellW - fishW) / 2 +
                          sin(_swim.value * pi + i) * 6,
                      top:
                          cellH * (i ~/ columns) +
                          (cellH - fishW * fishAspect) / 2 +
                          cos(_swim.value * pi + i * 2) * 4,
                      child: Fish(
                        width: fishW,
                        color: _colors[i],
                        facingLeft: rtl,
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class Fish extends StatelessWidget {
  const Fish({
    super.key,
    required this.width,
    required this.color,
    this.facingLeft = false,
  });

  final double width;
  final Color color;
  final bool facingLeft;

  @override
  Widget build(BuildContext context) {
    return Transform.flip(
      flipX: facingLeft,
      child: SizedBox(
        width: width,
        height: width * fishAspect,
        child: PropPicture(
          asset: propPath(fishPictures[max(0, fishPalette.indexOf(color))]),
          fallback: _FishPainter(color),
        ),
      ),
    );
  }
}

class _FishPainter extends CustomPainter {
  _FishPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    // Drawn 0.6 as tall as wide, centred in the picture's box.
    final w = size.width;
    final h = w * 0.6;
    canvas.translate(0, (size.height - h) / 2);
    final body = Paint()..color = color;
    // Tail on the left, head on the right.
    final tail = Path()
      ..moveTo(w * 0.28, h * 0.5)
      ..lineTo(0, h * 0.15)
      ..lineTo(0, h * 0.85)
      ..close();
    canvas.drawPath(tail, body);
    canvas.drawOval(Rect.fromLTWH(w * 0.18, h * 0.1, w * 0.8, h * 0.8), body);
    canvas.drawCircle(
      Offset(w * 0.78, h * 0.4),
      h * 0.09,
      Paint()..color = Colors.white,
    );
    canvas.drawCircle(
      Offset(w * 0.8, h * 0.4),
      h * 0.045,
      Paint()..color = const Color(0xFF3D3227),
    );
  }

  @override
  bool shouldRepaint(_FishPainter old) => old.color != color;
}
