import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:flame/events.dart';
import 'package:flame/cache.dart';
import 'package:flame/game.dart';
import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../../content/letter_sounds_pack.dart';

/// Balloon colours from the warm Mediterranean palette.
const List<Color> balloonColors = [
  Color(0xFF2B7A9B), // sea blue
  Color(0xFFC8643B), // terracotta
  Color(0xFF7A8B3C), // olive
  Color(0xFFD9A441), // saffron
];

/// Smallest balloon diameter in logical pixels. CLAUDE.md asks for touch
/// targets of at least 72 px for ages 2–3; balloons stay well above it.
const double minBalloonDiameter = 120;

/// Where a balloon is, for screen readers (see `TapChoiceView`).
@immutable
class BalloonSlot {
  const BalloonSlot({
    required this.id,
    required this.label,
    required this.rect,
  });

  final String id;
  final String label;

  /// In the game's own coordinates (the same as the GameWidget's box).
  final Rect rect;
}

/// Flame scene of the "tap the right choice" template: floating balloons, each
/// carrying one letter.
class TapChoiceGame<T extends ChoiceItem> extends FlameGame {
  TapChoiceGame({
    required this.onChoiceTapped,
    required this.fontFamily,
    required this.textDirection,
    this._semanticLabel,
  });

  final void Function(T item) onChoiceTapped;
  final String fontFamily;
  final TextDirection textDirection;
  final String Function(T item)? _semanticLabel;
  final Map<String, ChoiceBalloon> _balloons = {};
  List<T> _pending = const [];

  /// The balloons on screen, for the semantics layer over the game.
  final ValueNotifier<List<BalloonSlot>> slots = ValueNotifier(const []);

  @override
  Color backgroundColor() => const Color(0x00000000);

  /// Replaces the balloons with a new set of choices.
  void showChoices(List<T> items) {
    _pending = items;
    if (hasLayout) _layout();
  }

  /// The size the balloons were last laid out for.
  final Vector2 _laidOutFor = Vector2.zero();

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    // GameWidget calls this on every rebuild of the screen (e.g. when Yako's
    // pose changes right after a tap), not only when the size changes.
    // Laying out again then would replace a popping balloon by a fresh one,
    // so the child never saw the pop.
    if (_pending.isNotEmpty && size != _laidOutFor) _layout();
  }

  /// Label read by screen readers: the item's own label, else its glyph.
  String labelOf(T item) => _semanticLabel?.call(item) ?? item.glyph;

  /// Taps the balloon of [id] as if a finger had (screen readers, tests).
  void tapChoice(String id) => _balloons[id]?.tap();

  void _layout() {
    _laidOutFor.setFrom(size);
    for (final balloon in _balloons.values) {
      balloon.removeFromParent();
    }
    _balloons.clear();

    // Right to left in Arabic, so reading order matches the language.
    final items = textDirection == TextDirection.rtl
        ? _pending.reversed.toList()
        : _pending;
    final count = items.length;
    final slot = size.x / count;
    final diameter = max(
      minBalloonDiameter,
      min(slot * 0.8, size.y * 0.6),
    ).toDouble();

    for (var i = 0; i < count; i++) {
      final balloon = ChoiceBalloon(
        item: items[i],
        color: balloonColors[i % balloonColors.length],
        diameter: diameter,
        fontFamily: fontFamily,
        textDirection: textDirection,
        onTap: (item) => onChoiceTapped(item as T),
      )..position = Vector2(slot * (i + 0.5), size.y * 0.5);
      _balloons[items[i].id] = balloon;
      add(balloon);
    }
    _publishSlots();
  }

  /// Layout can happen while Flutter lays out the GameWidget, when widgets
  /// can't rebuild, so the slots are published just after.
  void _publishSlots() => scheduleMicrotask(() {
    slots.value = [
      for (final b in _balloons.values)
        if (!b.isPopping)
          BalloonSlot(
            id: b.item.id,
            label: labelOf(b.item as T),
            rect: Rect.fromCenter(
              center: Offset(b.position.x, b.position.y),
              width: b.size.x,
              height: b.size.y,
            ),
          ),
    ];
  });

  /// Pops the balloon of [item]: it puffs up, bursts into rubber shards,
  /// a ring and confetti, and is gone.
  void celebrate(T item) {
    final balloon = _balloons[item.id];
    if (balloon == null) return;
    balloon.pop();
    _publishSlots();
  }

  /// Gentle "not this one" shake. No sound of failure, no red cross.
  void wobble(T item) => _balloons[item.id]?.wobble();

  @override
  void onRemove() {
    slots.value = const [];
    super.onRemove();
  }
}

class ChoiceBalloon extends PositionComponent with TapCallbacks {
  ChoiceBalloon({
    required this.item,
    required this.color,
    required double diameter,
    required this.fontFamily,
    required this.textDirection,
    required this.onTap,
  }) : super(size: Vector2.all(diameter), anchor: Anchor.center);

  final ChoiceItem item;
  final Color color;
  final String fontFamily;
  final TextDirection textDirection;
  final void Function(ChoiceItem item) onTap;

  /// Seconds of each motion, played by hand in [update] so the tap bump, the
  /// wobble and the pop never fight over the same scale.
  static const double bumpTime = 0.16;
  static const double wobbleTime = 0.5;
  static const double inflateTime = 0.14;

  double? _bump;
  double? _wobble;
  double? _pop;
  TextComponent? _label;

  bool get isPopping => _pop != null;

  /// Text size that fits a label of [length] characters in a balloon.
  static double fontSizeFor(double radius, int length) =>
      radius * 1.1 * min(1.0, 2.4 / max(length, 1));

  /// Largest side of the label's ink, as a share of the diameter. Leaves room
  /// for the shine near the rim and for tashkeel above and below.
  static const double inkShare = 0.56;

  @override
  Future<void> onLoad() async {
    final radius = size.x / 2;
    final item = this.item;
    if (item is PictureChoiceItem) {
      add(
        CircleComponent(
          radius: radius * 0.8,
          anchor: Anchor.center,
          position: Vector2(radius, radius),
          paint: Paint()..color = const Color(0xF2FFFFFF),
        ),
      );
      // Not awaited: the balloon floats and takes taps while the picture
      // loads.
      _addPicture(item.pictureAsset, radius);
    }
    if (item.glyph.isNotEmpty) {
      final style = TextStyle(
        fontFamily: fontFamily,
        // Longer labels such as a time (`12:30`) shrink to fit.
        fontSize: fontSizeFor(radius, item.glyph.length),
        color: const Color(0xFFFFFFFF),
        fontWeight: FontWeight.w700,
        height: 1.0,
      );
      final label = TextComponent(
        text: item.glyph,
        anchor: Anchor.center,
        position: Vector2(radius, radius),
        textRenderer: TextPaint(textDirection: textDirection, style: style),
      );
      _label = label;
      add(label);
      // Not awaited: the label is placed on its line box first, then moved
      // onto its real ink once measured.
      unawaited(_centreOnInk(style));
    }
    // Slow bob up and down.
    add(
      MoveByEffect(
        Vector2(0, -12),
        EffectController(
          duration: 1.2 + Random().nextDouble() * 0.6,
          alternate: true,
          infinite: true,
          curve: Curves.easeInOut,
        ),
      ),
    );
  }

  /// Arabic letters carry tashkeel and sit high in their line box, so the
  /// line box's centre is not the letter's centre. Measure the real ink and
  /// centre (and fit) the label on it.
  Future<void> _centreOnInk(TextStyle style) async {
    final ink = await measureInk(item.glyph, style, textDirection);
    final label = _label;
    if (ink == null || label == null || isRemoved) return;
    final radius = size.x / 2;
    final placement = placeInk(
      ink: ink,
      box: Size(label.size.x, label.size.y),
      radius: radius,
    );
    label
      ..scale = Vector2.all(placement.scale)
      ..position = Vector2(placement.centre.dx, placement.centre.dy);
  }

  /// Picture assets are full paths, so the cache has no prefix.
  static final Images _pictures = Images(prefix: '');

  Future<void> _addPicture(String asset, double radius) async {
    try {
      final image = await _pictures.load(asset);
      if (isRemoved) return;
      add(
        SpriteComponent(
          sprite: Sprite(image),
          size: Vector2.all(radius * 1.5),
          anchor: Anchor.center,
          position: Vector2(radius, radius),
        ),
      );
    } catch (_) {
      // A missing picture leaves a plain balloon; content tests catch it.
    }
  }

  @override
  void render(Canvas canvas) {
    final r = size.x / 2;
    final centre = Offset(r, r);
    // String, with a little curve.
    final string = Path()
      ..moveTo(r, size.y + r * 0.08)
      ..quadraticBezierTo(r - r * 0.12, size.y + r * 0.35, r, size.y + r * 0.7);
    canvas.drawPath(
      string,
      Paint()
        ..color = const Color(0xFF8A7A66)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    // Knot.
    final knot = Path()
      ..moveTo(r, size.y - r * 0.04)
      ..lineTo(r - r * 0.09, size.y + r * 0.1)
      ..lineTo(r + r * 0.09, size.y + r * 0.1)
      ..close();
    canvas.drawPath(knot, Paint()..color = _shade(color, 0.8));
    // Body with a soft light from the top left.
    canvas.drawCircle(
      centre,
      r,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset(r * 0.7, r * 0.6),
          r * 1.4,
          [_shade(color, 1.18), color, _shade(color, 0.82)],
          const [0, 0.55, 1],
        ),
    );
    // Shine: a small slanted oval near the rim, clear of the label.
    canvas
      ..save()
      ..translate(r * 0.42, r * 0.42)
      ..rotate(-pi / 4)
      ..drawOval(
        Rect.fromCenter(center: Offset.zero, width: r * 0.3, height: r * 0.13),
        Paint()..color = const Color(0x88FFFFFF),
      )
      ..restore();
  }

  static Color _shade(Color c, double f) => Color.from(
    alpha: c.a,
    red: (c.r * f).clamp(0.0, 1.0),
    green: (c.g * f).clamp(0.0, 1.0),
    blue: (c.b * f).clamp(0.0, 1.0),
  );

  @override
  void onTapDown(TapDownEvent event) => tap();

  /// A tap from a finger or a screen reader.
  void tap() {
    if (isPopping) return;
    // Instant feedback on every tap (well under 100 ms).
    _bump = 0;
    onTap(item);
  }

  @override
  void update(double dt) {
    super.update(dt);
    var s = 1.0;
    var sx = 1.0;
    var sy = 1.0;
    var turn = 0.0;
    final bump = _bump;
    if (bump != null) {
      final t = (bump + dt) / bumpTime;
      _bump = t >= 1 ? null : bump + dt;
      s *= 1 + 0.08 * sin(min(t, 1) * pi);
    }
    final wobble = _wobble;
    if (wobble != null) {
      final t = (wobble + dt) / wobbleTime;
      _wobble = t >= 1 ? null : wobble + dt;
      final k = min(t, 1.0);
      final fade = 1 - k;
      turn = sin(k * pi * 4) * 0.16 * fade;
      // A soft "deflate and re-inflate".
      final squash = sin(k * pi) * 0.1;
      sx *= 1 + squash * 0.4;
      sy *= 1 - squash;
    }
    final pop = _pop;
    if (pop != null) {
      final t = pop + dt;
      _pop = t;
      if (t >= inflateTime) {
        _burst();
        return;
      }
      final k = Curves.easeIn.transform(t / inflateTime);
      s *= 1 + 0.3 * k;
      // Stretch a little sideways just before it bursts.
      sx *= 1 + 0.08 * k;
    }
    scale.setValues(s * sx, s * sy);
    angle = turn;
  }

  void pop() {
    if (isPopping) return;
    _pop = 0;
    _wobble = null;
    // Stop the bob so the burst happens where the balloon is.
    for (final effect in children.whereType<Effect>().toList()) {
      effect.removeFromParent();
    }
  }

  void _burst() {
    final p = parent;
    if (p != null && !isRemoving) {
      p.add(PopBurst(color: color, radius: size.x / 2)..position = position);
      removeFromParent();
    }
  }

  void wobble() {
    if (isPopping) return;
    _wobble = 0;
  }
}

/// What is left of a popped balloon: a flash, a ring, rubber shards and
/// confetti stars flying out, gone after [duration] seconds.
class PopBurst extends PositionComponent {
  PopBurst({required this.color, required this.radius, Random? random})
    : _random = random ?? Random(),
      super(anchor: Anchor.center);

  final Color color;
  final double radius;
  final Random _random;

  static const double duration = 0.9;
  static const int shardCount = 10;
  static const int starCount = 18;

  double _t = 0;
  late final List<_Bit> _shards = [
    for (var i = 0; i < shardCount; i++)
      _Bit.random(_random, i * 2 * pi / shardCount, radius, 2.2, 0.16, 0.26),
  ];
  late final List<_Bit> _stars = [
    for (var i = 0; i < starCount; i++)
      _Bit.random(_random, _random.nextDouble() * 2 * pi, radius, 3.2, 10, 20),
  ];

  @override
  void update(double dt) {
    _t += dt;
    if (_t >= duration) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    final k = (_t / duration).clamp(0.0, 1.0);
    final fade = 1 - Curves.easeIn.transform(k);
    // Flash and ring.
    if (k < 0.35) {
      final f = k / 0.35;
      canvas.drawCircle(
        Offset.zero,
        radius * (0.7 + 0.5 * f),
        Paint()
          ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.7 * (1 - f)),
      );
    }
    canvas.drawCircle(
      Offset.zero,
      radius * (0.9 + 0.9 * Curves.easeOutCubic.transform(k)),
      Paint()
        ..color = color.withValues(alpha: 0.8 * fade)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6 * fade + 1,
    );
    final gravity = radius * 2.4;
    for (final s in _shards) {
      final p = s.at(k, gravity);
      canvas
        ..save()
        ..translate(p.dx, p.dy)
        ..rotate(s.spin * k * 6);
      final w = s.size * radius;
      final path = Path()
        ..moveTo(-w, -w * 0.4)
        ..lineTo(w, -w * 0.2)
        ..lineTo(-w * 0.2, w * 0.6)
        ..close();
      canvas
        ..drawPath(path, Paint()..color = color.withValues(alpha: fade))
        ..restore();
    }
    for (final (i, s) in _stars.indexed) {
      final p = s.at(k, gravity);
      final c = balloonColors[i % balloonColors.length];
      canvas.drawPath(
        _star(p, s.size / 2, s.size / 4.5, s.spin * k * 4),
        Paint()..color = c.withValues(alpha: fade),
      );
    }
  }

  static Path _star(Offset c, double outer, double inner, double turn) {
    final path = Path();
    for (var k = 0; k < 10; k++) {
      final r = k.isEven ? outer : inner;
      final a = turn + k * pi / 5 - pi / 2;
      final p = c + Offset(cos(a), sin(a)) * r;
      k == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    return path..close();
  }
}

class _Bit {
  _Bit(this.direction, this.speed, this.size, this.spin);

  factory _Bit.random(
    Random random,
    double direction,
    double radius,
    double reach,
    double minSize,
    double maxSize,
  ) => _Bit(
    direction + random.nextDouble() * 0.4,
    radius * reach * (0.6 + random.nextDouble() * 0.4),
    minSize + random.nextDouble() * (maxSize - minSize),
    random.nextDouble() * 2 - 1,
  );

  final double direction;
  final double speed;
  final double size;
  final double spin;

  Offset at(double k, double gravity) {
    final out = Curves.easeOutCubic.transform(k) * speed;
    return Offset(cos(direction) * out, sin(direction) * out + gravity * k * k);
  }
}

/// Where a label goes so that its ink, not its line box, sits in the middle
/// of a balloon of [radius], no larger than [ChoiceBalloon.inkShare] of the
/// diameter. [ink] is in the label's own box of size [box]; the result is
/// the label's centre in balloon coordinates and its scale.
({Offset centre, double scale}) placeInk({
  required Rect ink,
  required Size box,
  required double radius,
}) {
  final most = radius * 2 * ChoiceBalloon.inkShare;
  final side = max(ink.width, ink.height);
  final scale = side <= 0 ? 1.0 : min(1.0, most / side);
  final offset = ink.center - Offset(box.width / 2, box.height / 2);
  return (centre: Offset(radius, radius) - offset * scale, scale: scale);
}

/// The box that [text] actually covers when painted (its ink), measured from
/// its pixels. `null` where it can't be measured (e.g. a headless test).
Future<Rect?> measureInk(
  String text,
  TextStyle style,
  TextDirection direction,
) async {
  try {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: direction,
    )..layout();
    // Room around the line box: marks can reach outside it.
    final pad = style.fontSize ?? 40;
    final w = (painter.width + pad * 2).ceil();
    final h = (painter.height + pad * 2).ceil();
    final recorder = ui.PictureRecorder();
    painter.paint(Canvas(recorder), Offset(pad, pad));
    final picture = recorder.endRecording();
    final image = await picture.toImage(w, h);
    final data = await image.toByteData();
    picture.dispose();
    image.dispose();
    painter.dispose();
    if (data == null) return null;
    final bounds = inkBounds(data.buffer.asUint8List(), w, h);
    return bounds?.shift(Offset(-pad, -pad));
  } catch (_) {
    return null;
  }
}

/// Bounds of the non-transparent pixels of an RGBA image.
Rect? inkBounds(Uint8List rgba, int width, int height) {
  var left = width, top = height, right = -1, bottom = -1;
  for (var y = 0; y < height; y++) {
    final row = y * width * 4;
    for (var x = 0; x < width; x++) {
      if (rgba[row + x * 4 + 3] > 24) {
        if (x < left) left = x;
        if (x > right) right = x;
        if (y < top) top = y;
        if (y > bottom) bottom = y;
      }
    }
  }
  if (right < 0) return null;
  return Rect.fromLTRB(
    left.toDouble(),
    top.toDouble(),
    right + 1.0,
    bottom + 1.0,
  );
}
