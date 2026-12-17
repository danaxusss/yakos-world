import 'package:flutter_test/flutter_test.dart';
import 'package:yakos_world/activities/number_choice/number_beach_games.dart';
import 'package:yakos_world/activities/number_choice/number_game.dart';
import 'package:yakos_world/l10n/generated/app_localizations_ar.dart';
import 'package:yakos_world/l10n/generated/app_localizations_en.dart';
import 'package:yakos_world/l10n/generated/app_localizations_fr.dart';
import 'package:yakos_world/profiles/age_band.dart';

void main() {
  group('take away', () {
    test('leaves the answer, takes at least one, stays within 10', () {
      for (var left = 1; left <= 9; left++) {
        for (var seed = 0; seed < 30; seed++) {
          final (total, taken) = takeAway(left, seed);
          expect(taken, greaterThanOrEqualTo(1));
          expect(total - taken, left);
          expect(total, lessThanOrEqualTo(10));
          expect(takeAway(left, seed), (total, taken), reason: 'stable');
        }
      }
    });

    test('skill ids name the subtraction', () {
      const round = NumberRound(target: 3, seed: 7);
      final (total, taken) = takeAway(3, 7);
      expect(subtractGame.roundSkill(round), 'math.subtract.$total-$taken');
    });

    test('answers are within 9 and never below 1', () {
      for (final band in AgeBand.values) {
        final items = subtractGame.items(band);
        expect(items.length, greaterThanOrEqualTo(2));
        expect(items.first.value, greaterThanOrEqualTo(1));
        expect(items.last.value, lessThanOrEqualTo(9));
      }
    });

    test('the answer reads naturally', () {
      expect(
        AppLocalizationsEn().differenceAnswer(5, 2, 3),
        '5 take away 2 leaves 3!',
      );
      expect(
        AppLocalizationsFr().differenceAnswer(5, 2, 3),
        '5 moins 2, il en reste 3 !',
      );
      expect(AppLocalizationsAr().differenceAnswer(5, 2, 3), contains('3'));
    });
  });

  group('clock', () {
    test('times are o\'clock or half past, from 1:00 to 12:30', () {
      expect(const ClockTime(2).glyph, '1:00');
      expect(const ClockTime(7).glyph, '3:30');
      expect(const ClockTime(25).glyph, '12:30');
      expect(const ClockTime(7).hour, 3);
      expect(const ClockTime(7).minute, 30);
      expect(const ClockTime(6).isHalfPast, isFalse);
      final all = clockGame.items(AgeBand.brightStars);
      expect(all.length, 24);
      expect(all.map((t) => t.id).toSet().length, 24);
      for (final band in AgeBand.values) {
        expect(clockGame.items(band).length, greaterThanOrEqualTo(3));
      }
    });

    test('skill ids and clips name the time', () {
      expect(clockGame.skill(7), 'math.clock.3-30');
      expect(
        clockGame.roundSkill(const NumberRound(target: 24, seed: 0)),
        'math.clock.12-00',
      );
      expect(clockGame.clipsFor('fr', const ClockTime(7)), [
        'assets/audio/fr/clock/3_30.mp3',
      ]);
      // Plain numbers keep their number clip.
      expect(countingGame.clipsFor('en', countingGame.itemOf(4)), [
        'assets/audio/en/numbers/4.mp3',
      ]);
    });

    test('times read naturally in each language', () {
      expect(AppLocalizationsEn().clockOClock('3'), "It's 3 o'clock!");
      expect(AppLocalizationsEn().clockHalfPast('3'), "It's half past 3!");
      expect(AppLocalizationsFr().clockOClock('1'), 'Il est une heure !');
      expect(
        AppLocalizationsFr().clockHalfPast('4'),
        'Il est 4 heures et demie !',
      );
      expect(AppLocalizationsAr().clockOClock('3'), contains('الثّالِثَةُ'));
      expect(AppLocalizationsAr().clockHalfPast('12'), contains('النِّصْف'));
    });
  });

  group('dirham shop', () {
    test('coins add up to the amount and are real dirham coins', () {
      for (var total = 1; total <= 20; total++) {
        for (var seed = 0; seed < 20; seed++) {
          final coins = dirhamCoins(total, seed);
          expect(coins.fold<int>(0, (a, b) => a + b), total);
          expect(coins.every(dirhamCoinValues.contains), isTrue);
          expect(coins.length, lessThanOrEqualTo(8));
          expect(dirhamCoins(total, seed), coins, reason: 'stable');
        }
      }
    });

    test('amounts stay small for little ones and reach 20', () {
      expect(dirhamGame.range(AgeBand.littleExplorers).max, 3);
      expect(dirhamGame.range(AgeBand.brightStars).max, 20);
      expect(dirhamGame.skill(12), 'math.money.12');
    });

    test('Arabic counts dirhams with the right plural', () {
      expect(AppLocalizationsAr().dirhamCount(2), 'دِرْهَمان!');
      expect(AppLocalizationsAr().dirhamCount(5), '5 دَراهِم!');
      expect(AppLocalizationsAr().dirhamCount(12), '12 دِرْهَمًا!');
      expect(AppLocalizationsEn().dirhamCount(1), 'One dirham!');
      expect(AppLocalizationsFr().dirhamCount(7), '7 dirhams !');
    });
  });

  test('new games have their own skill prefixes', () {
    final prefixes = {
      for (final g in [
        countingGame,
        addingGame,
        findNumberGame,
        nextNumberGame,
        subtractGame,
        clockGame,
        dirhamGame,
      ])
        g.skillPrefix,
    };
    expect(prefixes.length, 7);
  });
}
