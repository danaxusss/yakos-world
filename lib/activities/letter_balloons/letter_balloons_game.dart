import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flame/particles.dart';
import 'package:flutter/painting.dart';

import '../tap_choice/tap_choice_game.dart';
import 'letter_balloons.dart';

/// Flame scene of "Letter balloons": balloons float up from the bottom, each
/// with a letter. Balloons that float away are simply gone; new ones keep
/// coming, so there is no rush.
class LetterBalloonsGame extends FlameGame {
  LetterBalloonsGame({
    required this.session,
    required this.onBalloonTapped,
    required this.fontFamily,
    required this.textDirection,
    required this.speed,
    Random? random,
  }) : _random = random ?? Random();

  LetterBalloonsSession session;
  final void Function(BalloonLetter balloon) onBalloonTapped;
  final String fontFamily;
  final TextDirection textDirection;

  /// Rising speed in logical pixels per second.
  final double speed;
  final Random _random;
  final Map<String, RisingBalloon> _balloons = {};
  double _sinceSpawn = 0;
  int _lastLane = -1;

  /// No new balloons while the friend celebrates a finished round.
  bool holdSpawning = false;

  static const double diameter = minBalloonDiameter;

  @override
  Color backgroundColor() => const Color(0x00000000);

  /// Time between two balloons: a new one about every diameter of rise.
  double get spawnInterval => diameter * 1.1 / speed;

  int get balloonCount => _balloons.length;

  int get targetsVisible => _balloons.values
      .where((b) => !b.popping && b.letter.letter.id == session.target.id)
      .length;

  @override
  void update(double dt) {
    super.update(dt);
    if (holdSpawning || !hasLayout) return;
    _sinceSpawn += dt;
    if (_sinceSpawn >= spawnInterval || _balloons.isEmpty) {
      _sinceSpawn = 0;
      spawn();
    }
  }

  /// Sends up one more balloon in a lane different from the last one.
  void spawn() {
    final lanes = max(2, (size.x / (diameter * 1.3)).floor());
    var lane = _random.nextInt(lanes);
    if (lane == _lastLane) lane = (lane + 1) % lanes;
    _lastLane = lane;
    final item = session.nextBalloon(targetsVisible: targetsVisible);
    final balloon = RisingBalloon(
      item: item,
      color: balloonColors[item.serial % balloonColors.length],
      diameter: diameter,
      fontFamily: fontFamily,
      textDirection: textDirection,
      speed: speed,
      onTap: (b) => onBalloonTapped(b as BalloonLetter),
      onGone: () => _balloons.remove(item.id),
    )..position = Vector2(size.x / lanes * (lane + 0.5), size.y + diameter);
    _balloons[item.id] = balloon;
    add(balloon);
  }

  /// Pops [balloon] with a burst of confetti.
  void celebrate(BalloonLetter balloon) {
    final b = _balloons.remove(balloon.id);
    if (b == null) return;
    b.pop();
    add(_confetti(b.absolutePosition.clone()));
  }

  void wobble(BalloonLetter balloon) => _balloons[balloon.id]?.wobble();

  /// Lets every balloon float off and starts the sky afresh.
  void clearSky() {
    for (final b in _balloons.values) {
      b.pop();
    }
    _balloons.clear();
    _sinceSpawn = 0;
  }

  ParticleSystemComponent _confetti(Vector2 at) {
    return ParticleSystemComponent(
      position: at,
      particle: Particle.generate(
        count: 20,
        lifespan: 0.8,
        generator: (i) => AcceleratedParticle(
          acceleration: Vector2(0, 400),
          speed: Vector2(
            _random.nextDouble() * 400 - 200,
            -_random.nextDouble() * 400,
          ),
          child: CircleParticle(
            radius: 4 + _random.nextDouble() * 4,
            paint: Paint()..color = balloonColors[i % balloonColors.length],
          ),
        ),
      ),
    );
  }
}

/// A balloon from the tap-choice template that rises until it leaves the
/// sky.
class RisingBalloon extends ChoiceBalloon {
  RisingBalloon({
    required BalloonLetter super.item,
    required super.color,
    required super.diameter,
    required super.fontFamily,
    required super.textDirection,
    required super.onTap,
    required this.speed,
    required this.onGone,
  });

  final double speed;
  final void Function() onGone;
  bool popping = false;

  BalloonLetter get letter => item as BalloonLetter;

  @override
  void update(double dt) {
    super.update(dt);
    position.y -= speed * dt;
    if (position.y < -size.y) {
      onGone();
      removeFromParent();
    }
  }

  @override
  void pop() {
    popping = true;
    super.pop();
  }
}
