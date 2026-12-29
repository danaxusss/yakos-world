import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// One picture of the logo: its file in `assets/intro/` and its place on the
/// 1300 x 1410 drawing (cut by `tools/intro/cut_logo.py`).
class LogoPart {
  const LogoPart(this.file, this.left, this.top, this.right, this.bottom);

  final String file;
  final double left, top, right, bottom;

  Rect get rect => Rect.fromLTRB(left, top, right, bottom);
  String get asset => 'assets/intro/$file.png';
}

/// The Yako's World logo with its opening animation, drawn at [time] seconds.
///
/// The little Earth bounces in, the letters pop up one by one, Yako jumps out
/// from behind them and waves, and the Arabic name unrolls. From [settled] on
/// it is the finished logo, with Yako still waving.
class LogoStage extends StatelessWidget {
  const LogoStage({super.key, required this.time, this.background = true});

  final double time;

  /// The sunny backdrop. Off for a see-through logo (video export).
  final bool background;

  /// When everything is in place.
  static const double settled = 2.9;

  /// The splash screen colour, so the app opens into the intro without a jump.
  static const Color sand = Color(0xFFF6E7C8);

  static const Size canvas = Size(1300, 1410);

  static const LogoPart plate = LogoPart('plate', 29, 414, 1257, 1147);
  static const LogoPart globe = LogoPart('globe', 406, 835, 701, 1083);
  static const LogoPart sparkle = LogoPart('sparkle', 617, 797, 676, 858);
  static const LogoPart body = LogoPart('yako_body', 643, 22, 1096, 614);
  static const LogoPart arm = LogoPart('yako_arm', 915, 222, 1096, 417);
  static const LogoPart ribbon = LogoPart('ribbon_ar', 130, 1101, 1159, 1387);

  /// "Yako's Wrld" in reading order; the Earth is the o of World.
  static const List<LogoPart> letters = [
    LogoPart('y', 63, 459, 351, 800),
    LogoPart('a', 305, 532, 527, 789),
    LogoPart('k', 523, 448, 750, 782),
    LogoPart('o', 728, 531, 972, 785),
    LogoPart('apostrophe', 949, 460, 1051, 608),
    LogoPart('s', 1009, 535, 1213, 795),
    LogoPart('w', 67, 792, 446, 1110),
    LogoPart('r', 696, 843, 876, 1088),
    LogoPart('l', 862, 776, 979, 1095),
    LogoPart('d', 967, 795, 1224, 1113),
  ];

  /// Every picture, to load before the animation starts.
  static const List<LogoPart> parts = [
    plate,
    globe,
    sparkle,
    body,
    arm,
    ribbon,
    ...letters,
  ];

  static const Offset _shoulder = Offset(940.5, 380.75);

  /// When letter [i] pops up. `tools/intro/make_intro_sound.py` plays a note
  /// at the same moments.
  static double letterStart(int i) => 0.8 + i * 0.09;

  /// Progress from 0 to 1 of a move that starts at [start].
  double _at(double start, double length, [Curve curve = Curves.linear]) =>
      curve.transform(((time - start) / length).clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) {
    // Always left to right: the logo is a picture, also in Arabic.
    final logo = Directionality(
      textDirection: TextDirection.ltr,
      child: FittedBox(
        child: SizedBox.fromSize(
          size: canvas,
          child: Stack(clipBehavior: Clip.none, children: _logo()),
        ),
      ),
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        if (background)
          CustomPaint(
            painter: _SunPainter(time: time, show: _at(0.35, 0.8)),
          ),
        LayoutBuilder(
          builder: (context, box) => Padding(
            padding: EdgeInsets.all(box.biggest.shortestSide * 0.06),
            child: logo,
          ),
        ),
        CustomPaint(painter: _StarBurst(_at(2.0, 1.5))),
      ],
    );
  }

  List<Widget> _logo() {
    // Earth: two bounces in the middle of the screen, then to its place.
    final fly = _at(0.4, 0.45, Curves.easeInOutCubic);
    final home = globe.rect.center;
    final middle = canvas.center(Offset.zero);
    final bounce = time < 0.4
        ? -70 * math.sin(math.pi * (time / 0.4)).abs()
        : 0.0;
    final turn = (1 - fly) * 0.25 * math.sin(time * 14);
    final idle = 0.05 * math.sin((time - 0.85) * 2.4) * _at(0.85, 0.4);

    // Yako: hidden behind the letters, then up with a small overshoot.
    final up = _at(1.75, 0.55, const Cubic(0.3, 1.35, 0.5, 1));
    final yakoDrop = (1 - up) * 540;
    final wave = 0.26 * math.sin((time - 2.15) * 9) * _at(2.15, 0.25);
    final sway = 0.018 * math.sin((time - 2.15) * 4.5) * _at(2.15, 0.4);

    // The plate and everything on it breathes a little once it is there.
    final twinkle = _at(1.75, 0.35, Curves.easeOutBack);
    return [
      if (time > 1.75)
        Positioned.fill(
          child: Transform.translate(
            offset: Offset(0, yakoDrop),
            child: Transform.rotate(
              angle: sway,
              origin: const Offset(820, 600) - middle,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  _place(arm, angle: wave, pivot: _shoulder),
                  _place(body),
                ],
              ),
            ),
          ),
        ),
      _place(plate, scale: _at(0.5, 0.5, Curves.easeOutBack), pivot: home),
      for (final (i, letter) in letters.indexed)
        _place(
          letter,
          scale: _at(letterStart(i), 0.4, const Cubic(0.3, 1.9, 0.5, 1)),
          shift: Offset(0, (1 - _at(letterStart(i), 0.25)) * 60),
          angle: (1 - _at(letterStart(i), 0.4)) * (i.isEven ? -0.4 : 0.4),
        ),
      _place(
        globe,
        shift:
            Offset.lerp(middle - home, Offset.zero, fly)! + Offset(0, bounce),
        scale: 1.9 - 0.9 * fly,
        angle: turn + idle,
      ),
      _place(
        sparkle,
        scale: twinkle * (1 + 0.18 * math.sin(time * 6)),
        angle: 0.2 * math.sin(time * 3),
      ),
      _place(
        ribbon,
        scale: _at(2.2, 0.5, Curves.easeOutBack),
        flat: true,
        pivot: ribbon.rect.center,
      ),
    ];
  }

  Widget _place(
    LogoPart part, {
    double scale = 1,
    double angle = 0,
    Offset shift = Offset.zero,
    Offset? pivot,
    bool flat = false,
  }) {
    final centre = (pivot ?? part.rect.center) - part.rect.center;
    // A picture squeezed to nothing cannot be drawn.
    final s = scale.abs() < 0.001 ? 0.0 : scale;
    return Positioned.fromRect(
      rect: part.rect.shift(shift),
      child: Visibility(
        visible: s != 0,
        child: Transform(
          alignment: Alignment.center,
          origin: centre,
          transform: Matrix4.identity()
            ..rotateZ(angle)
            ..scaleByDouble(s, flat ? 0.6 + 0.4 * s : s, 1, 1),
          child: Image.asset(
            part.asset,
            fit: BoxFit.fill,
            filterQuality: FilterQuality.medium,
            gaplessPlayback: true,
            excludeFromSemantics: true,
          ),
        ),
      ),
    );
  }
}

/// Soft turning sun rays on the splash colour.
class _SunPainter extends CustomPainter {
  const _SunPainter({required this.time, required this.show});

  final double time;
  final double show;

  @override
  void paint(Canvas canvas, Size size) {
    final all = Offset.zero & size;
    canvas.drawRect(all, Paint()..color = LogoStage.sand);
    if (show == 0) return;
    canvas.save();
    canvas.clipRect(all);
    final centre = all.center;
    final reach = size.longestSide;
    const rays = 14;
    final ray = Paint()..color = Color.fromRGBO(255, 210, 90, 0.38 * show);
    for (var i = 0; i < rays; i++) {
      final a = time * 0.12 + i * 2 * math.pi / rays;
      const half = math.pi / rays / 2;
      canvas.drawPath(
        Path()
          ..moveTo(centre.dx, centre.dy)
          ..lineTo(
            centre.dx + reach * math.cos(a - half),
            centre.dy + reach * math.sin(a - half),
          )
          ..lineTo(
            centre.dx + reach * math.cos(a + half),
            centre.dy + reach * math.sin(a + half),
          )
          ..close(),
        ray,
      );
    }
    final glow = Rect.fromCircle(center: centre, radius: reach * 0.55);
    canvas.drawRect(
      all,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Color.fromRGBO(255, 250, 225, 0.95 * show),
            const Color.fromRGBO(255, 250, 225, 0),
          ],
        ).createShader(glow),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SunPainter old) => old.time != time || old.show != show;
}

/// Little stars that fly out from behind the logo when Yako appears.
class _StarBurst extends CustomPainter {
  const _StarBurst(this.t);

  final double t;

  static const List<Color> _colors = [
    Color(0xFFFFD21F),
    Color(0xFFF0786A),
    Color(0xFF3FA3DC),
    Color(0xFF27A694),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 1) return;
    final unit = size.shortestSide;
    final out = Curves.easeOutCubic.transform(t);
    final fade = t < 0.6 ? 1.0 : (1 - t) / 0.4;
    for (var i = 0; i < 22; i++) {
      final a = i * 2 * math.pi / 22 + (i % 3) * 0.12;
      final far = unit * (0.62 + 0.3 * ((i * 7) % 5) / 5);
      final at =
          size.center(Offset.zero) +
          Offset(math.cos(a) * 1.25, math.sin(a)) *
              (unit * 0.28 + far * out * 0.6) +
          Offset(0, unit * 0.12 * t * t);
      final r = unit * (0.014 + 0.008 * (i % 3));
      final star = _star(at, r, a + t * 4);
      final dark = Color.fromRGBO(74, 33, 26, fade);
      canvas.drawPath(
        star,
        Paint()..color = _colors[i % 4].withValues(alpha: fade),
      );
      canvas.drawPath(
        star,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = r * 0.22
          ..color = dark,
      );
    }
  }

  static Path _star(Offset c, double r, double turn) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final a = turn + i * math.pi / 5;
      final p = c + Offset(math.cos(a), math.sin(a)) * (i.isEven ? r : r * 0.5);
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    return path..close();
  }

  @override
  bool shouldRepaint(_StarBurst old) => old.t != t;
}
