import 'dart:math';

import '../../learning/adaptive_difficulty.dart';
import '../../profiles/age_band.dart';

/// How much of the hiding animal peeks out of the bush at first: a lot for
/// toddlers, just the ears for the oldest children.
double firstPeekFor(AgeBand band) => switch (band) {
  AgeBand.littleExplorers => 0.6,
  AgeBand.curiousMinds => 0.5,
  AgeBand.youngLearners => 0.4,
  AgeBand.brightStars => 0.3,
};

/// Choices at the start: more pictures for older children. Toddlers always
/// keep two.
AdaptiveDifficulty hidingDifficultyFor(AgeBand band) => switch (band) {
  AgeBand.littleExplorers || AgeBand.curiousMinds => const AdaptiveDifficulty(),
  AgeBand.youngLearners => const AdaptiveDifficulty(level: 2),
  AgeBand.brightStars => const AdaptiveDifficulty(level: 3),
};

/// The part of the animal that shows above the bush, from 0 to 1. Each
/// rustle of the bush (a tap, or another guess) shows a bit more; finding
/// the animal shows all of it.
class Peek {
  Peek(this.first) : assert(first > 0 && first <= 1), _shown = first;

  static const double step = 0.15;
  static const double most = 0.9;

  final double first;
  double _shown;
  bool _out = false;

  double get shown => _out ? 1 : _shown;
  bool get isOut => _out;

  /// Shows a bit more, but never the whole animal before it is found.
  void more() => _shown = max(_shown, min(most, _shown + step));

  /// The animal jumps out of the bush.
  void out() => _out = true;
}
