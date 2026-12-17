import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../profiles/age_band.dart';
import '../counting/counting.dart';

/// One round of a number game: the number to find, and a seed so the picture
/// for the round is stable while the child plays it.
class NumberRound {
  const NumberRound({required this.target, required this.seed});

  final int target;
  final int seed;
}

/// A Number Beach activity built on the tap-choice template: a picture on
/// top asks a question whose answer is a number, and the child pops the
/// balloon with that number.
///
/// Each activity is just this configuration; the screen, session, adaptive
/// difficulty and progress tracking are shared.
class NumberGame {
  const NumberGame({
    required this.id,
    required this.skillPrefix,
    required this.range,
    required this.question,
    required this.questionClips,
    required this.answer,
    required this.answerClips,
    required this.scene,
  });

  /// Activity id, also used for the saved difficulty.
  final String id;

  /// Progress skill ids are `math.<skillPrefix>.<number>`.
  final String skillPrefix;

  /// Numbers that can be the answer, per age band.
  final ({int min, int max}) Function(AgeBand band) range;

  final String Function(AppLocalizations l10n, NumberRound round) question;
  final List<String> Function(String lang, NumberRound round) questionClips;

  /// Said when the right balloon is popped.
  final String Function(AppLocalizations l10n, NumberRound round) answer;
  final List<String> Function(String lang, NumberRound round) answerClips;

  /// The picture of the round. [repeat] says the question again.
  final Widget Function(
    BuildContext context,
    NumberRound round,
    VoidCallback repeat,
  )
  scene;

  List<NumberItem> items(AgeBand band) {
    final r = range(band);
    return [for (var n = r.min; n <= r.max; n++) NumberItem(n)];
  }

  String skill(int number) => 'math.$skillPrefix.$number';
}

/// Splits [total] (2 or more) into two groups of at least one, the same way
/// every time for the same [seed].
(int, int) splitSum(int total, int seed) {
  assert(total >= 2);
  final a = 1 + Random(seed).nextInt(total - 1);
  return (a, total - a);
}

/// The numbers shown before the missing [target]: up to [length] of them,
/// never below 1.
List<int> numbersBefore(int target, {int length = 3}) => [
  for (var n = max(1, target - length); n < target; n++) n,
];

/// Sum ranges: tiny sums for toddlers, up to 10 from age 4.
({int min, int max}) addingRange(AgeBand band) => switch (band) {
  AgeBand.littleExplorers => (min: 2, max: 3),
  AgeBand.curiousMinds => (min: 2, max: 5),
  AgeBand.youngLearners => (min: 2, max: 10),
  AgeBand.brightStars => (min: 5, max: 10),
};

/// Numbers to recognise: up to 20 for the oldest band.
({int min, int max}) findNumberRange(AgeBand band) => switch (band) {
  AgeBand.littleExplorers => (min: 1, max: 3),
  AgeBand.curiousMinds => (min: 1, max: 5),
  AgeBand.youngLearners => (min: 1, max: 10),
  AgeBand.brightStars => (min: 1, max: 20),
};

/// The missing number of a sequence: at least 2, so one number comes before.
({int min, int max}) nextNumberRange(AgeBand band) => switch (band) {
  AgeBand.littleExplorers => (min: 2, max: 3),
  AgeBand.curiousMinds => (min: 2, max: 5),
  AgeBand.youngLearners => (min: 3, max: 10),
  AgeBand.brightStars => (min: 5, max: 20),
};
