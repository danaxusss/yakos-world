import 'package:flutter_test/flutter_test.dart';
import 'package:yakos_world/activities/counting/counting.dart';
import 'package:yakos_world/l10n/generated/app_localizations_ar.dart';
import 'package:yakos_world/l10n/generated/app_localizations_en.dart';
import 'package:yakos_world/l10n/generated/app_localizations_fr.dart';
import 'package:yakos_world/profiles/age_band.dart';

void main() {
  test('number ranges follow the age bands', () {
    expect(countingItems(AgeBand.littleExplorers).map((n) => n.value), [
      1,
      2,
      3,
    ]);
    expect(countingItems(AgeBand.curiousMinds).last.value, 5);
    expect(countingItems(AgeBand.youngLearners).length, 10);
    expect(countingRange(AgeBand.brightStars).max, 10);
  });

  test('numbers use Western digits and stable ids', () {
    const n = NumberItem(7);
    expect(n.glyph, '7');
    expect(countingSkill(n), 'math.count.7');
    expect(n, const NumberItem(7));
  });

  test('fish count uses each language\'s plural forms', () {
    final en = AppLocalizationsEn();
    expect(en.fishCount(1), 'One fish!');
    expect(en.fishCount(3), '3 fish!');
    final ar = AppLocalizationsAr();
    expect(ar.fishCount(1), 'سمكة واحدة!');
    expect(ar.fishCount(2), 'سمكتان!');
    expect(ar.fishCount(3), '3 سمكات!');
    expect(ar.fishCount(11), '11 سمكة!');
    final fr = AppLocalizationsFr();
    expect(fr.fishCount(1), 'Un poisson !');
    expect(fr.fishCount(4), '4 poissons !');
  });
}
