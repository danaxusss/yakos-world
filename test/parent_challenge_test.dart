import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:yakos_world/parent/parent_challenge.dart';

void main() {
  test('challenges use 2 to 9 and offer four different choices', () {
    final random = Random(7);
    for (var i = 0; i < 500; i++) {
      final c = ParentChallenge.random(random);
      expect(c.a, inInclusiveRange(2, 9));
      expect(c.b, inInclusiveRange(2, 9));
      expect(c.choices.toSet().length, 4);
      expect(c.choices, contains(c.answer));
      expect(c.check(c.answer), isTrue);
      for (final wrong in c.choices.where((x) => x != c.answer)) {
        expect(c.check(wrong), isFalse);
      }
    }
  });
}
