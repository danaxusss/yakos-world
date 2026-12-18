import '../../content/letter_sounds_pack.dart';
import '../../profiles/age_band.dart';
import '../../content/numerals.dart';

/// A number the child can pick in the counting game.
class NumberItem implements ChoiceItem {
  const NumberItem(this.value);

  final int value;

  @override
  String get id => '$value';

  /// Western digits, as used in Moroccan schools. An Eastern Arabic digits
  /// option comes with the settings for numerals.
  @override
  String get glyph => formatNumber(value);

  @override
  bool operator ==(Object other) => other is NumberItem && other.value == value;

  @override
  int get hashCode => value.hashCode;
}

/// Numbers to count, per age band, from the plan: up to 3 for toddlers, 5
/// for 3–4, then 10.
({int min, int max}) countingRange(AgeBand band) => switch (band) {
  AgeBand.littleExplorers => (min: 1, max: 3),
  AgeBand.curiousMinds => (min: 1, max: 5),
  AgeBand.youngLearners => (min: 1, max: 10),
  AgeBand.brightStars => (min: 3, max: 10),
};

List<NumberItem> countingItems(AgeBand band) {
  final range = countingRange(band);
  return [for (var n = range.min; n <= range.max; n++) NumberItem(n)];
}

/// Skill id for progress, e.g. `math.count.4`.
String countingSkill(NumberItem item) => 'math.count.${item.value}';
