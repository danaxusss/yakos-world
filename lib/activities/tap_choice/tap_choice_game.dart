import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:flame/events.dart';
import 'package:flame/cache.dart';
import 'package:flame/game.dart';
import 'package:flame/particles.dart';
import 'package:flutter/animation.dart';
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

/// Flame scene of the "tap the right choice" template: floating balloons, each
/// carrying one letter.
class TapChoiceGame<T extends ChoiceItem> extends FlameGame {
  TapChoiceGame({
    required this.onChoiceTapped,
    required this.fontFamily,
    required this.textDirection,
  });

  final void Function(T item) onChoiceTapped;
  final String fontFamily;
  final TextDirection textDirection;
  final Map<String, ChoiceBalloon> _balloons = {};
  List<T> _pending = const [];

  @override
  Color backgroundColor() => const Color(0x00000000);

  /// Replaces the balloons with a new set of choices.
  void showChoices(List<T> items) {
    _pending = items;
    if (hasLayout) _layout();
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    if (_pending.isNotEmpty) _layout();
  }

  void _layout() {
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
  }

  /// Pops the balloon of [item] with a burst of confetti.
  void celebrate(T item) {
    final balloon = _balloons[item.id];
    if (balloon == null) return;
    balloon.pop();
    add(_confetti(balloon.absolutePosition.clone()));
  }

  /// Gentle "not this one" shake. No sound of failure, no red cross.
  void wobble(T item) => _balloons[item.id]?.wobble();

  ParticleSystemComponent _confetti(Vector2 at) {
    final random = Random();
    return ParticleSystemComponent(
      position: at,
      particle: Particle.generate(
        count: 24,
        lifespan: 0.9,
        generator: (i) => AcceleratedParticle(
          acceleration: Vector2(0, 400),
          speed: Vector2(
            random.nextDouble() * 400 - 200,
            -random.nextDouble() * 400,
          ),
          child: CircleParticle(
            radius: 4 + random.nextDouble() * 4,
            paint: Paint()..color = balloonColors[i % balloonColors.length],
          ),
        ),
      ),
    );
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
  bool _popping = false;

  @override
  Future<void> onLoad() async {
    final radius = size.x / 2;
    add(CircleComponent(radius: radius, paint: Paint()..color = color));
    // Shine, so it reads as a balloon.
    add(
      CircleComponent(
        radius: radius * 0.18,
        position: Vector2(radius * 0.45, radius * 0.35),
        paint: Paint()..color = const Color(0x55FFFFFF),
      ),
    );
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
    add(
      TextComponent(
        text: item.glyph,
        anchor: Anchor.center,
        position: Vector2(radius, radius * 0.95),
        textRenderer: TextPaint(
          textDirection: textDirection,
          style: TextStyle(
            fontFamily: fontFamily,
            // Longer labels such as a time (`12:30`) shrink to fit.
            fontSize: radius * 1.1 * min(1.0, 2.4 / max(item.glyph.length, 1)),
            color: const Color(0xFFFFFFFF),
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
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
    // String under the balloon.
    final paint = Paint()
      ..color = const Color(0xFF8A7A66)
      ..strokeWidth = 2;
    canvas.drawLine(
      Offset(size.x / 2, size.y),
      Offset(size.x / 2, size.y + size.y * 0.35),
      paint,
    );
  }

  @override
  void onTapDown(TapDownEvent event) {
    if (_popping) return;
    // Instant feedback on every tap (well under 100 ms).
    add(
      ScaleEffect.to(
        Vector2.all(1.08),
        EffectController(duration: 0.08, reverseDuration: 0.08),
      ),
    );
    onTap(item);
  }

  void pop() {
    _popping = true;
    add(
      SequenceEffect([
        ScaleEffect.to(Vector2.all(1.3), EffectController(duration: 0.15)),
        ScaleEffect.to(Vector2.all(0.01), EffectController(duration: 0.12)),
        RemoveEffect(),
      ]),
    );
  }

  void wobble() {
    add(
      SequenceEffect([
        RotateEffect.by(0.18, EffectController(duration: 0.08)),
        RotateEffect.by(-0.36, EffectController(duration: 0.16)),
        RotateEffect.by(0.18, EffectController(duration: 0.08)),
      ]),
    );
  }
}
