import 'package:flutter_test/flutter_test.dart';
import 'package:yakos_world/activities/number_choice/number_beach_games.dart';
import 'package:yakos_world/activities/number_choice/number_game.dart';
import 'package:yakos_world/l10n/generated/app_localizations_ar.dart';
import 'package:yakos_world/l10n/generated/app_localizations_en.dart';
import 'package:yakos_world/l10n/generated/app_localizations_fr.dart';
import 'package:yakos_world/profiles/age_band.dart';

void main() {
  test('sums split into two groups of at least one', () {
    for (var total = 2; total <= 10; total++) {
      for (var seed = 0; seed < 20; seed++) {
        final (a, b) = splitSum(total, seed);
        expect(a, greaterThanOrEqualTo(1));
        expect(b, greaterThanOrEqualTo(1));
        expect(a + b, total);
        expect(splitSum(total, seed), (a, b), reason: 'stable per seed');
      }
    }
  });

  test('sequences show up to three numbers before the gap', () {
    expect(numbersBefore(2), [1]);
    expect(numbersBefore(3), [1, 2]);
    expect(numbersBefore(7), [4, 5, 6]);
    expect(numbersBefore(12), [9, 10, 11]);
  });

  test('every game has an answer at least 1 and two choices per band', () {
    for (final game in [
      countingGame,
      addingGame,
      findNumberGame,
      nextNumberGame,
    ]) {
      for (final band in AgeBand.values) {
        final items = game.items(band);
        expect(items.length, greaterThanOrEqualTo(2), reason: game.id);
        expect(items.first.value, greaterThanOrEqualTo(1));
      }
    }
    // Sums and sequences need a number before or a split: never below 2.
    for (final band in AgeBand.values) {
      expect(addingGame.items(band).first.value, greaterThanOrEqualTo(2));
      expect(nextNumberGame.items(band).first.value, greaterThanOrEqualTo(2));
    }
  });

  test('toddlers stay within 3; the oldest reach 20', () {
    for (final game in [addingGame, findNumberGame, nextNumberGame]) {
      expect(game.range(AgeBand.littleExplorers).max, 3);
    }
    expect(findNumberGame.range(AgeBand.brightStars).max, 20);
  });

  test('skill ids keep the counting ones and are unique per game', () {
    expect(countingGame.skill(4), 'math.count.4');
    final prefixes = {
      for (final g in [
        countingGame,
        addingGame,
        findNumberGame,
        nextNumberGame,
      ])
        g.skillPrefix,
    };
    expect(prefixes.length, 4);
  });

  test('sum answers read naturally in each language', () {
    expect(AppLocalizationsEn().sumAnswer(2, 3, 5), '2 and 3 make 5!');
    expect(AppLocalizationsFr().sumAnswer(2, 3, 5), '2 et 3, ça fait 5 !');
    expect(AppLocalizationsAr().sumAnswer(2, 3, 5), contains('5'));
  });
}
