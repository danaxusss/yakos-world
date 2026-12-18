import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../profiles/age_band.dart';
import '../counting/counting.dart';
import '../../content/numerals.dart';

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
    this.itemOf = NumberItem.new,
    this.skillOf,
    this.itemClips,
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

  /// The balloon for an answer value: a plain number by default, or e.g. a
  /// [ClockTime] whose balloon reads `3:30`.
  final NumberItem Function(int value) itemOf;

  /// Progress skill id of a round, when it needs more than the answer (e.g.
  /// `math.subtract.5-2`). Defaults to [skill] of the answer.
  final String Function(NumberRound round)? skillOf;

  /// Voice clips naming a balloon a toddler pops by exploring. Defaults to
  /// the number's clip.
  final List<String> Function(String lang, NumberItem item)? itemClips;

  List<NumberItem> items(AgeBand band) {
    final r = range(band);
    return [for (var n = r.min; n <= r.max; n++) itemOf(n)];
  }

  String skill(int number) => 'math.$skillPrefix.${itemOf(number).id}';

  String roundSkill(NumberRound round) =>
      skillOf?.call(round) ?? skill(round.target);

  List<String> clipsFor(String lang, NumberItem item) =>
      itemClips?.call(lang, item) ??
      ['assets/audio/$lang/numbers/${item.value}.mp3'];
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

/// How many shells roll away so that [left] stay: at least one, never more
/// than are left, and never more than 10 shells in all. Stable per [seed].
(int total, int taken) takeAway(int left, int seed) {
  assert(left >= 1 && left <= 9);
  final most = max(1, min(left, 10 - left));
  final taken = 1 + Random(seed).nextInt(most);
  return (left + taken, taken);
}

/// Differences to find: tiny for toddlers, up to 9 (from 10) for ages 6–8.
({int min, int max}) subtractRange(AgeBand band) => switch (band) {
  AgeBand.littleExplorers => (min: 1, max: 2),
  AgeBand.curiousMinds => (min: 1, max: 3),
  AgeBand.youngLearners => (min: 1, max: 5),
  AgeBand.brightStars => (min: 1, max: 9),
};

/// A time on the clock, o'clock or half past, as a balloon that reads
/// `3:00` or `3:30`. Its [value] counts half hours: 6 is 3:00, 7 is 3:30.
class ClockTime extends NumberItem {
  const ClockTime(super.value) : assert(value >= 2 && value <= 25);

  /// 1 to 12.
  int get hour => value ~/ 2;
  int get minute => value.isOdd ? 30 : 0;
  bool get isHalfPast => minute == 30;

  String get _minutes => isHalfPast ? '30' : '00';

  @override
  String get id => '$hour-$_minutes';

  @override
  String get glyph => formatDigits('$hour:$_minutes');
}

/// Times to read: from 1:00, the first hours for younger children, the whole
/// clock face (to 12:30) for ages 6–8.
({int min, int max}) clockRange(AgeBand band) => switch (band) {
  AgeBand.littleExplorers || AgeBand.curiousMinds => (min: 2, max: 7),
  AgeBand.youngLearners => (min: 2, max: 13),
  AgeBand.brightStars => (min: 2, max: 25),
};

/// Moroccan dirham coins used in the shop.
const List<int> dirhamCoinValues = [10, 5, 2, 1];

/// Coins that make [total] dirhams, biggest first. Each step takes the
/// biggest coin that fits or, now and then, the next one down, so the same
/// amount looks different from round to round. Stable per [seed].
List<int> dirhamCoins(int total, int seed) {
  assert(total >= 1);
  final random = Random(seed);
  final coins = <int>[];
  var rest = total;
  while (rest > 0) {
    final fits = dirhamCoinValues.where((c) => c <= rest).toList();
    final pick = fits.length > 1 && random.nextInt(3) == 0 ? fits[1] : fits[0];
    coins.add(pick);
    rest -= pick;
  }
  return coins..sort((a, b) => b.compareTo(a));
}

/// Amounts to add up: 1, 2 and 5 dirham coins for the youngest, up to 20
/// dirhams for ages 6–8.
({int min, int max}) dirhamRange(AgeBand band) => switch (band) {
  AgeBand.littleExplorers => (min: 1, max: 3),
  AgeBand.curiousMinds => (min: 1, max: 5),
  AgeBand.youngLearners => (min: 2, max: 10),
  AgeBand.brightStars => (min: 5, max: 20),
};
