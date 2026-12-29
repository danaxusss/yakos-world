import 'package:clock/clock.dart';

import 'sounds.dart';

/// Keeps sound effects from piling up or repeating until they annoy.
///
/// - The same moment never plays two rewards (a game and Yako's happy pose
///   often both ask for one): the first wins, unless a bigger one follows.
/// - Giggles, rewards and try-agains need a pause before they play again. A
///   quick repeat becomes a soft tap, so every tap is still answered.
class SfxLimiter {
  final Map<Sfx, DateTime> _last = {};

  /// Rewards from small to big. A reward also quiets the smaller ones.
  static const List<Sfx> rewards = [Sfx.correct, Sfx.star, Sfx.celebrate];

  /// How long a sound keeps itself (and smaller rewards) from playing again.
  static const Map<Sfx, Duration> pauses = {
    Sfx.correct: Duration(milliseconds: 900),
    Sfx.star: Duration(milliseconds: 1500),
    Sfx.celebrate: Duration(seconds: 3),
    Sfx.tryAgain: Duration(seconds: 2),
    Sfx.giggle: Duration(seconds: 6),
  };

  /// Two requests this close together come from the same tap.
  static const Duration sameMoment = Duration(milliseconds: 150);

  /// What to play now for [sfx]: itself, a soft tap, or nothing.
  Sfx? admit(Sfx sfx) {
    final now = clock.now();
    final rank = rewards.indexOf(sfx);
    final blockers = rank < 0 ? [sfx] : rewards.sublist(rank);
    var repeated = false;
    for (final blocker in blockers) {
      final last = _last[blocker];
      final pause = pauses[blocker];
      if (last == null || pause == null) continue;
      // The clock can jump back (a changed device time): don't stay silent.
      final since = now.difference(last);
      if (since.isNegative || since >= pause) continue;
      if (since < sameMoment) return null;
      repeated = true;
    }
    if (repeated) {
      // The finish of a game has its own voice and party; only taps need an
      // answer.
      return sfx == Sfx.star || sfx == Sfx.celebrate ? null : Sfx.tap;
    }
    _last[sfx] = now;
    return sfx;
  }
}
