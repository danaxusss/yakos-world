import 'dart:math';

/// How Yako moves. Each value is also the name of a trigger in Yako's future
/// Rive state machine (see `assets/characters/yako/README.md`), so swapping
/// the PNG renderer for Rive does not change any screen.
enum YakoMotion {
  /// Soft breathing, played every few seconds while nothing else happens.
  idle(Duration(milliseconds: 1600)),

  /// Two happy hops with a squash on landing: a right answer, a finished game.
  celebrate(Duration(milliseconds: 1100)),

  /// A warm nod: "try again", "you can do it".
  encourage(Duration(milliseconds: 900)),

  /// A slow side-to-side sway while Yako thinks or listens.
  think(Duration(milliseconds: 2000)),

  /// A friendly rock while Yako waves hello.
  wave(Duration(milliseconds: 1200)),

  /// A quick small hop when the child taps Yako.
  giggle(Duration(milliseconds: 500));

  const YakoMotion(this.duration);

  /// How long one play of the motion lasts.
  final Duration duration;
}

/// Where Yako is at one moment of a motion. Offsets are fractions of Yako's
/// height so the motion looks the same at every size.
class YakoFrame {
  const YakoFrame({
    this.lift = 0,
    this.scaleX = 1,
    this.scaleY = 1,
    this.turn = 0,
  });

  /// How far up Yako is, as a fraction of his height (0 = resting).
  final double lift;
  final double scaleX;
  final double scaleY;

  /// Rotation in radians around his feet. Positive leans toward the reading
  /// direction's end; the widget mirrors it in right-to-left layouts.
  final double turn;

  static const YakoFrame rest = YakoFrame();
}

/// Yako's frame for [motion] at progress [t] (0 to 1). Every motion starts and
/// ends at [YakoFrame.rest], so motions can follow each other without a jump.
YakoFrame yakoFrame(YakoMotion motion, double t) {
  final p = t.clamp(0.0, 1.0);
  final s = sin(pi * p); // 0 → 1 → 0 over the motion.
  final fade = 1 - p; // Big at first, then settles.
  switch (motion) {
    case YakoMotion.idle:
      return YakoFrame(scaleY: 1 + 0.025 * s, scaleX: 1 - 0.012 * s);
    case YakoMotion.celebrate:
      // Two hops; squash just before take-off and on each landing.
      final hop = sin(2 * pi * p).abs();
      final squash = pow(1 - hop, 6) * s * 0.12;
      return YakoFrame(
        lift: 0.16 * hop,
        scaleY: 1 - squash + 0.04 * hop,
        scaleX: 1 + squash - 0.02 * hop,
      );
    case YakoMotion.encourage:
      return YakoFrame(
        turn: 0.07 * sin(4 * pi * p) * fade,
        lift: 0.02 * s,
        scaleY: 1 + 0.02 * s,
      );
    case YakoMotion.think:
      return YakoFrame(turn: 0.05 * sin(2 * pi * p), scaleY: 1 + 0.01 * s);
    case YakoMotion.wave:
      return YakoFrame(turn: 0.06 * sin(4 * pi * p) * fade, lift: 0.015 * s);
    case YakoMotion.giggle:
      return YakoFrame(
        lift: 0.07 * s,
        scaleY: 1 + 0.05 * s,
        scaleX: 1 - 0.03 * s,
      );
  }
}
