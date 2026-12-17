import 'dart:math';

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../app/app_services.dart';
import '../audio/sounds.dart';

/// Things on the world map that a child can poke at.
enum MapThing { sun, cloud, boat, bird, fish }

/// A tap reaction that plays for [MapLifeScene.reactionSeconds].
@immutable
class MapReaction {
  const MapReaction(this.thing, this.index, this.start, this.at);

  final MapThing thing;

  /// Which cloud or bird (0 for the sun and the boat).
  final int index;

  /// Scene time, in seconds, when the reaction started.
  final double start;

  /// Where the tap landed (used by fish).
  final Offset at;
}

/// Where everything on the sea is at scene time [t]: drifting clouds, a
/// bobbing boat, flying gulls and the sun. Pure maths, so it can be tested
/// and hit-tested without drawing.
class MapLifeScene {
  MapLifeScene(this.size, {this.rtl = false});

  final Size size;
  final bool rtl;

  static const int clouds = 4;
  static const int birds = 2;
  static const double reactionSeconds = 1.4;

  double _x(double x) => rtl ? size.width - x : x;

  /// The sun sits high above the second island, which is a low one.
  Offset get sun => Offset(_x(min(260, size.width * 0.3)), 58);
  static const double sunRadius = 34;

  Offset cloud(int i, double t) {
    final span = size.width + 240;
    final speed = 9.0 + i * 3;
    final x = (i * span / clouds + t * speed) % span - 120;
    return Offset(_x(x), 34.0 + (i.isEven ? 0 : 30));
  }

  double cloudScale(int i) => 0.8 + (i % 3) * 0.2;

  Offset boat(double t) {
    final half = size.width / 2;
    final x = half + (half - 90) * sin(t * 0.045);
    return Offset(_x(x), size.height - 34 + 3 * sin(t * 2));
  }

  /// True when the boat sails toward the end of the reading direction.
  bool boatForward(double t) => cos(t * 0.045) >= 0;

  Offset bird(int i, double t) {
    final span = size.width + 120;
    final x = (t * 34 + i * span / birds) % span - 60;
    return Offset(_x(x), 120.0 + i * 36 + 16 * sin(t * 0.8 + i));
  }

  /// What a tap at [p] hits at time [t], or null for open water.
  (MapThing, int)? hit(Offset p, double t) {
    if ((p - sun).distance < sunRadius + 14) return (MapThing.sun, 0);
    for (var i = 0; i < birds; i++) {
      if ((p - bird(i, t)).distance < 40) return (MapThing.bird, i);
    }
    if ((p - boat(t)).distance < 50) return (MapThing.boat, 0);
    for (var i = 0; i < clouds; i++) {
      final c = cloud(i, t);
      final s = cloudScale(i);
      if ((p.dx - c.dx).abs() < 60 * s && (p.dy - c.dy).abs() < 32 * s) {
        return (MapThing.cloud, i);
      }
    }
    return null;
  }
}

/// The living sea under the islands: waves, clouds, gulls, a boat, the sun
/// and fish that jump where the child taps. Every tap gets a reaction and a
/// sound. Still when the platform asks for reduced motion (or [animate] is
/// false), but taps still answer.
class MapLife extends StatefulWidget {
  const MapLife({super.key, required this.size, this.animate = true});

  final Size size;
  final bool animate;

  /// Tests turn the drifting off so `pumpAndSettle` can settle.
  static bool ambient = true;

  @override
  State<MapLife> createState() => _MapLifeState();
}

class _MapLifeState extends State<MapLife> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_onTick);
  final ValueNotifier<double> _time = ValueNotifier(0);
  final List<MapReaction> _reactions = [];
  Duration _base = Duration.zero;
  Duration _last = Duration.zero;
  bool _moving = false;

  /// Reactions still need frames even when ambient motion is off.
  Duration? _reactionUntil;

  bool get _ambient =>
      widget.animate &&
      MapLife.ambient &&
      !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _moving = _ambient;
    _sync();
  }

  void _sync() {
    final want = _moving || _reactionUntil != null;
    if (want && !_ticker.isActive) {
      _base += _last;
      _last = Duration.zero;
      _ticker.start();
    } else if (!want && _ticker.isActive) {
      _ticker.stop();
    }
  }

  void _onTick(Duration elapsed) {
    _last = elapsed;
    final now = _base + elapsed;
    _time.value = now.inMicroseconds / 1e6;
    final until = _reactionUntil;
    if (until != null && now >= until) {
      _reactionUntil = null;
      _reactions.removeWhere(
        (r) => _time.value - r.start > MapLifeScene.reactionSeconds,
      );
      if (!_moving) _ticker.stop();
    }
  }

  void _tap(TapDownDetails d) {
    final scene = MapLifeScene(
      widget.size,
      rtl: Directionality.of(context) == TextDirection.rtl,
    );
    final t = _time.value;
    final hit = scene.hit(d.localPosition, t);
    final (thing, index) = hit ?? (MapThing.fish, 0);
    _reactions
      ..removeWhere((r) => t - r.start > MapLifeScene.reactionSeconds)
      ..add(MapReaction(thing, index, t, d.localPosition));
    final sounds = AppServices.maybeOf(context)?.sounds;
    sounds?.play(switch (thing) {
      MapThing.sun => Sfx.star,
      MapThing.cloud => Sfx.whoosh,
      MapThing.boat => Sfx.correct,
      MapThing.bird => Sfx.giggle,
      MapThing.fish => Sfx.flip,
    });
    final now =
        _base +
        _last +
        Duration(
          microseconds: (MapLifeScene.reactionSeconds * 1e6).round() + 50000,
        );
    _reactionUntil = now;
    _sync();
    setState(() {}); // Repaint now, even before the next tick.
  }

  @override
  void dispose() {
    _ticker.dispose();
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: _tap,
      child: ValueListenableBuilder<double>(
        valueListenable: _time,
        builder: (context, t, _) => CustomPaint(
          size: widget.size,
          painter: MapLifePainter(
            MapLifeScene(widget.size, rtl: rtl),
            t,
            List.of(_reactions),
          ),
        ),
      ),
    );
  }
}

/// Draws the sea life of a [MapLifeScene] at time [t].
class MapLifePainter extends CustomPainter {
  MapLifePainter(this.scene, this.t, this.reactions);

  final MapLifeScene scene;
  final double t;
  final List<MapReaction> reactions;

  /// Progress (0 to 1) of the newest reaction on [thing] [index], or null.
  double? _react(MapThing thing, [int index = 0]) {
    for (final r in reactions.reversed) {
      if (r.thing == thing && r.index == index) {
        final p = (t - r.start) / MapLifeScene.reactionSeconds;
        if (p >= 0 && p <= 1) return p;
      }
    }
    return null;
  }

  @override
  void paint(Canvas canvas, Size size) {
    _waves(canvas, size);
    for (var i = 0; i < MapLifeScene.clouds; i++) {
      _cloud(canvas, i);
    }
    _sun(canvas);
    for (var i = 0; i < MapLifeScene.birds; i++) {
      _bird(canvas, i);
    }
    _boat(canvas);
    for (final r in reactions) {
      if (r.thing != MapThing.fish) continue;
      final p = (t - r.start) / MapLifeScene.reactionSeconds;
      if (p >= 0 && p <= 1) _fish(canvas, r.at, p);
    }
  }

  void _waves(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0x55FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final random = Random(7);
    final count = (size.width * size.height / 26000).round();
    for (var i = 0; i < count; i++) {
      final x = random.nextDouble() * size.width;
      final y = 160 + random.nextDouble() * max(0, size.height - 180);
      final phase = random.nextDouble() * pi * 2;
      final dy = 3 * sin(t * 1.4 + phase);
      final dx = 4 * cos(t * 0.7 + phase);
      final path = Path()
        ..moveTo(x + dx - 14, y + dy)
        ..quadraticBezierTo(x + dx - 7, y + dy - 6, x + dx, y + dy)
        ..quadraticBezierTo(x + dx + 7, y + dy - 6, x + dx + 14, y + dy);
      canvas.drawPath(path, paint);
    }
  }

  void _sun(Canvas canvas) {
    final c = scene.sun;
    final spin = _react(MapThing.sun);
    final angle =
        t * 0.25 + (spin == null ? 0 : Curves.easeOut.transform(spin) * pi * 2);
    final grow = spin == null ? 1.0 : 1 + 0.25 * sin(spin * pi);
    canvas
      ..save()
      ..translate(c.dx, c.dy)
      ..scale(grow)
      ..rotate(angle);
    final ray = Paint()..color = const Color(0xFFFFC93C);
    for (var i = 0; i < 10; i++) {
      canvas
        ..save()
        ..rotate(i * pi / 5);
      final path = Path()
        ..moveTo(-6, -MapLifeScene.sunRadius + 4)
        ..lineTo(0, -MapLifeScene.sunRadius - 14)
        ..lineTo(6, -MapLifeScene.sunRadius + 4)
        ..close();
      canvas
        ..drawPath(path, ray)
        ..restore();
    }
    canvas
      ..rotate(-angle)
      ..drawCircle(
        Offset.zero,
        MapLifeScene.sunRadius,
        Paint()..color = const Color(0xFFFFD95A),
      );
    // A happy face that laughs when tapped.
    final ink = Paint()..color = const Color(0xFF8A5A1E);
    canvas
      ..drawCircle(const Offset(-10, -6), 3.5, ink)
      ..drawCircle(const Offset(10, -6), 3.5, ink)
      ..drawCircle(
        const Offset(-18, 6),
        5,
        Paint()..color = const Color(0x55FF7A5A),
      )
      ..drawCircle(
        const Offset(18, 6),
        5,
        Paint()..color = const Color(0x55FF7A5A),
      );
    final mouth = Path()
      ..moveTo(-11, 5)
      ..quadraticBezierTo(0, spin == null ? 15 : 22, 11, 5);
    if (spin == null) {
      canvas.drawPath(
        mouth,
        Paint()
          ..color = ink.color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round,
      );
    } else {
      canvas.drawPath(mouth..close(), ink);
    }
    canvas.restore();
  }

  void _cloud(Canvas canvas, int i) {
    final c = scene.cloud(i, t);
    final s = scene.cloudScale(i);
    final rain = _react(MapThing.cloud, i);
    final squish = rain == null ? 0.0 : sin(rain * pi) * 0.12;
    canvas
      ..save()
      ..translate(c.dx, c.dy)
      ..scale(s * (1 + squish), s * (1 - squish));
    final white = Paint()..color = const Color(0xF2FFFFFF);
    canvas
      ..drawCircle(const Offset(-28, 6), 20, white)
      ..drawCircle(const Offset(0, -6), 28, white)
      ..drawCircle(const Offset(30, 6), 20, white)
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTRB(-46, 0, 48, 26),
          const Radius.circular(13),
        ),
        white,
      );
    if (rain != null) {
      final drop = Paint()..color = const Color(0xFF7CC7E8);
      final random = Random(i);
      for (var d = 0; d < 9; d++) {
        final x = -38 + random.nextDouble() * 76;
        final y = 30 + ((rain * 120 + random.nextDouble() * 60) % 70);
        canvas.drawOval(
          Rect.fromCenter(center: Offset(x, y), width: 5, height: 9),
          drop,
        );
      }
    }
    canvas.restore();
  }

  void _bird(Canvas canvas, int i) {
    final c = scene.bird(i, t);
    final up = _react(MapThing.bird, i);
    final lift = up == null ? 0.0 : -sin(up * pi) * 40;
    final flap = sin(t * (up == null ? 7 : 20) + i) * 8;
    final paint = Paint()
      ..color = const Color(0xFF3D3227)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final p = c + Offset(0, lift);
    final path = Path()
      ..moveTo(p.dx - 18, p.dy - flap)
      ..quadraticBezierTo(p.dx - 8, p.dy - 10, p.dx, p.dy)
      ..quadraticBezierTo(p.dx + 8, p.dy - 10, p.dx + 18, p.dy - flap);
    canvas.drawPath(path, paint);
  }

  void _boat(Canvas canvas) {
    final c = scene.boat(t);
    final hop = _react(MapThing.boat);
    final lift = hop == null ? 0.0 : -sin(hop * pi) * 26;
    final forward = scene.boatForward(t) != scene.rtl;
    canvas
      ..save()
      ..translate(c.dx, c.dy + lift)
      ..rotate(
        0.05 * sin(t * 2.2) + (hop == null ? 0 : sin(hop * pi * 2) * 0.12),
      )
      ..scale(forward ? 1 : -1, 1);
    // Hull, mast and a striped sail.
    final hull = Path()
      ..moveTo(-38, -6)
      ..lineTo(38, -6)
      ..lineTo(26, 12)
      ..lineTo(-26, 12)
      ..close();
    canvas
      ..drawPath(hull, Paint()..color = const Color(0xFFC8643B))
      ..drawLine(
        const Offset(-2, -6),
        const Offset(-2, -58),
        Paint()
          ..color = const Color(0xFF6B4A2E)
          ..strokeWidth = 3,
      );
    final sail = Path()
      ..moveTo(2, -56)
      ..lineTo(30, -12)
      ..lineTo(2, -12)
      ..close();
    canvas.drawPath(sail, Paint()..color = Colors.white);
    canvas.drawPath(
      Path()
        ..moveTo(2, -40)
        ..lineTo(19.6, -28.5)
        ..lineTo(2, -28.5)
        ..close(),
      Paint()..color = const Color(0xFF2B7A9B),
    );
    final flag = Path()
      ..moveTo(-2, -58)
      ..lineTo(-16, -53 + sin(t * 6) * 2)
      ..lineTo(-2, -48)
      ..close();
    canvas
      ..drawPath(flag, Paint()..color = const Color(0xFFD64541))
      ..restore();
    if (hop != null) {
      // Little "toot" puffs.
      final puff = Paint()..color = Color.fromRGBO(255, 255, 255, 1 - hop);
      for (var k = 0; k < 3; k++) {
        canvas.drawCircle(
          c +
              Offset(
                (forward ? 30 : -30) + k * 10.0 * (forward ? 1 : -1),
                -70 - hop * 30 - k * 8,
              ),
          5 + k * 2,
          puff,
        );
      }
    }
  }

  void _fish(Canvas canvas, Offset at, double p) {
    // Jumps up and over in an arc, with a splash at both ends.
    const reach = 70.0;
    final x = at.dx - reach / 2 + reach * p;
    final y = at.dy - sin(p * pi) * 60;
    final angle = atan2(-cos(p * pi) * 60 * pi, reach);
    final splash = Paint()
      ..color = Color.fromRGBO(255, 255, 255, (1 - p).clamp(0, 1))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    canvas.drawOval(
      Rect.fromCenter(
        center: at + const Offset(-reach / 2, 0),
        width: 30 + p * 30,
        height: 8 + p * 6,
      ),
      splash,
    );
    if (p > 0.85) {
      final q = (p - 0.85) / 0.15;
      canvas.drawOval(
        Rect.fromCenter(
          center: at + const Offset(reach / 2, 0),
          width: 20 + q * 30,
          height: 6 + q * 6,
        ),
        splash,
      );
    }
    if (p > 0.92) return;
    canvas
      ..save()
      ..translate(x, y)
      ..rotate(angle);
    final body = Paint()..color = const Color(0xFFF29A3A);
    canvas
      ..drawOval(const Rect.fromLTRB(-16, -8, 14, 8), body)
      ..drawPath(
        Path()
          ..moveTo(-14, 0)
          ..lineTo(-26, -9)
          ..lineTo(-26, 9)
          ..close(),
        body,
      )
      ..drawCircle(
        const Offset(7, -2),
        2.4,
        Paint()..color = const Color(0xFF3D3227),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(MapLifePainter old) =>
      old.t != t || old.reactions.length != reactions.length;
}
