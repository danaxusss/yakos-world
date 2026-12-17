import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:yakos_world/activities/sort/sort_it.dart';

void main() {
  test('every thing fits exactly one basket, and both baskets get some', () {
    for (var seed = 0; seed < 40; seed++) {
      final s = SortSession(itemCount: 6, random: Random(seed));
      final round = s.current;
      expect(round.items, hasLength(6));
      expect(round.baskets[0], isNot(round.baskets[1]));
      for (final item in round.items) {
        expect(
          round.baskets.where((b) => b.accepts(item.picture)),
          hasLength(1),
        );
      }
      for (final basket in round.baskets) {
        expect(round.items.where((i) => basket.accepts(i.picture)), isNotEmpty);
      }
    }
  });

  test('rounds alternate between colour and shape', () {
    final s = SortSession(totalRounds: 3, itemCount: 2, random: Random(1));
    final rules = <SortRule>[];
    while (true) {
      final round = s.current;
      rules.add(round.rule);
      expect(round.baskets.every((b) => b.rule == round.rule), isTrue);
      for (final item in [...round.items]) {
        expect(s.drop(item, round.basketOf(item)), SortOutcome.sorted);
      }
      expect(round.isDone, isTrue);
      if (s.isFinished) break;
      s.next();
    }
    expect(rules, hasLength(3));
    expect(rules[0], isNot(rules[1]));
    expect(rules[1], isNot(rules[2]));
  });

  test('a wrong basket is "try again", or "explored" for toddlers', () {
    for (final errorless in [false, true]) {
      final s = SortSession(
        totalRounds: 1,
        itemCount: 4,
        errorless: errorless,
        random: Random(7),
      );
      final round = s.current;
      final item = round.items.first;
      final wrong = round.baskets.firstWhere((b) => !b.accepts(item.picture));
      expect(
        s.drop(item, wrong),
        errorless ? SortOutcome.explored : SortOutcome.tryAgain,
      );
      expect(round.missed, contains(item.id));
      expect(round.waiting, contains(item));
      expect(s.drop(item, round.basketOf(item)), SortOutcome.sorted);
      expect(s.drop(item, round.basketOf(item)), SortOutcome.ignored);
      expect(round.placed[item.id], round.basketOf(item));
      expect(s.isFinished, isFalse);
    }
  });
}
