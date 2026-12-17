import 'dart:math';

import '../../profiles/age_band.dart';
import 'sequence_pack.dart';

/// Steps already in place at the start, so the youngest children only finish
/// the end of the sequence.
int prefilledFor(AgeBand band, int steps) => switch (band) {
  AgeBand.littleExplorers => max(0, steps - 3),
  AgeBand.curiousMinds => max(0, steps - 5),
  AgeBand.youngLearners || AgeBand.brightStars => 0,
};

enum PlaceOutcome {
  /// The card goes into the next place.
  placed,

  /// The last card was placed: the sequence is complete.
  finished,

  /// Not the next step: the card wobbles and Yako asks "what comes next?".
  /// Never a failure.
  tryAgain,

  /// Toddler mode: the card is named and the right card glows.
  shown,

  /// Card already placed, or the sequence is complete.
  ignored,
}

/// "Put the steps in order": the child taps the card that comes next.
class SequenceSession {
  SequenceSession({
    required this.pack,
    this.prefilled = 0,
    this.errorless = false,
    Random? random,
  }) : assert(prefilled >= 0 && prefilled < pack.steps.length) {
    _placed = prefilled;
    pool = [for (var i = prefilled; i < pack.steps.length; i++) i]
      ..shuffle(random ?? Random());
  }

  final SequencePack pack;
  final int prefilled;
  final bool errorless;

  /// Indexes into [SequencePack.steps] of the cards still to place, shuffled.
  late final List<int> pool;
  late int _placed;
  int wrongTaps = 0;

  /// How many places are filled, from the start.
  int get placedCount => _placed;
  bool get isFinished => _placed == pack.steps.length;
  SequenceStep? get expected => isFinished ? null : pack.steps[_placed];

  /// The pool card to hint at: the expected step.
  int? get hint => isFinished
      ? null
      : pool.firstWhere((i) => pack.steps[i].picture == expected!.picture);

  /// The child taps the pool card that shows step [stepIndex].
  PlaceOutcome tap(int stepIndex) {
    if (isFinished || !pool.contains(stepIndex)) return PlaceOutcome.ignored;
    final step = pack.steps[stepIndex];
    if (step.picture != expected!.picture) {
      wrongTaps++;
      return errorless ? PlaceOutcome.shown : PlaceOutcome.tryAgain;
    }
    // Cards with the same picture look the same, so any of them may fill
    // this place.
    pool.remove(stepIndex);
    _placed++;
    return isFinished ? PlaceOutcome.finished : PlaceOutcome.placed;
  }
}
