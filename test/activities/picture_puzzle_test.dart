import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:yakos_world/activities/picture_choice/picture.dart';
import 'package:yakos_world/activities/picture_choice/picture_choice_session.dart';
import 'package:yakos_world/activities/picture_choice/picture_puzzle.dart';
import 'package:yakos_world/activities/tap_choice/tap_choice_session.dart';

void main() {
  const levels = [1, 2, 3];

  test('patterns: the answer continues the repeating unit', () {
    for (final level in levels) {
      for (var seed = 0; seed < 200; seed++) {
        final p = patternPuzzle(level, Random(seed));
        expect(p.choices.length, level + 1);
        expect(p.choices.toSet().length, p.choices.length, reason: 'unique');
        expect(p.prompt.last, isNull, reason: 'gap at the end');
        final shown = p.prompt.whereType<Picture>().toList();
        expect(shown.length, inInclusiveRange(4, 7));
        final unit = p.skill.split('.').last;
        final u = unit.length;
        expect(patternUnits[level], contains(unit));
        // The sequence repeats with period u, and the answer continues it.
        final full = [...shown, p.choices[p.answer]];
        for (var i = u; i < full.length; i++) {
          expect(full[i], full[i - u]);
        }
      }
    }
  });

  test('patterns: level 1 changes colour only, level 2 shape only', () {
    for (var seed = 0; seed < 50; seed++) {
      final one = patternPuzzle(1, Random(seed));
      expect(
        one.prompt.whereType<Picture>().map((p) => p.shape).toSet(),
        hasLength(1),
      );
      final two = patternPuzzle(2, Random(seed));
      expect(
        two.prompt.whereType<Picture>().map((p) => p.color).toSet(),
        hasLength(1),
      );
    }
  });

  test('odd one out: exactly one picture differs', () {
    for (final level in levels) {
      for (var seed = 0; seed < 100; seed++) {
        final p = oddOneOutPuzzle(level, Random(seed));
        expect(p.choices.length, level == 1 ? 3 : 4);
        final odd = p.choices[p.answer];
        final rest = [...p.choices]..removeAt(p.answer);
        if (level == 3) {
          expect(rest.map((r) => r.shape).toSet(), hasLength(1));
          expect(rest.first.shape, isNot(odd.shape));
          expect(rest.map((r) => r.color).toSet(), hasLength(3));
        } else {
          expect(rest.toSet(), hasLength(1));
          expect(rest.first, isNot(odd));
        }
      }
    }
  });

  test('big and small: the answer is the biggest or the smallest', () {
    for (final level in levels) {
      for (var seed = 0; seed < 100; seed++) {
        final p = sizePuzzle(level, Random(seed));
        expect(p.choices.length, level + 1);
        final scales = p.choices.map((c) => c.scale).toList();
        final want = p.variant == 'biggest'
            ? scales.reduce(max)
            : scales.reduce(min);
        expect(p.choices[p.answer].scale, want);
        if (level == 1) expect(p.variant, 'biggest');
      }
    }
  });

  test('more or fewer: two groups, never equal', () {
    for (final level in levels) {
      for (var seed = 0; seed < 100; seed++) {
        final p = comparePuzzle(level, Random(seed));
        final [a, b] = p.choices.map((c) => c.count).toList();
        expect(a, isNot(b));
        if (level == 1) {
          expect((a - b).abs(), greaterThanOrEqualTo(2));
          expect(max(a, b), lessThanOrEqualTo(4));
          expect(p.variant, 'more');
        }
        final right = p.choices[p.answer].count;
        expect(right, p.variant == 'more' ? max(a, b) : min(a, b));
      }
    }
  });

  test('shapes hunt: exactly one picture has the asked shape', () {
    for (final level in [1, 2, 3]) {
      for (var seed = 0; seed < 100; seed++) {
        final p = shapeHuntPuzzle(level, Random(seed));
        expect(p.choices.length, level + 1);
        final target = p.choices[p.answer].shape;
        expect(p.variant, target.name);
        expect(p.skill, 'math.shape.${target.name}');
        expect(p.choices.where((c) => c.shape == target), hasLength(1));
        if (level == 1) {
          expect(p.choices.map((c) => c.color).toSet(), hasLength(1));
        }
      }
    }
  });

  group('session', () {
    PictureChoiceSession session({bool errorless = false}) =>
        PictureChoiceSession(
          makePuzzle: sizePuzzle,
          totalRounds: 3,
          errorless: errorless,
          random: Random(1),
        );

    test('a wrong tap asks again; the right one finishes the round', () {
      final s = session();
      final wrong = (s.current.answer + 1) % s.current.choices.length;
      expect(s.tap(wrong), TapOutcome.tryAgain);
      expect(s.firstTry, isFalse);
      expect(s.tap(s.current.answer), TapOutcome.correct);
      expect(s.tap(s.current.answer), TapOutcome.ignored);
      s.next();
      expect(s.firstTry, isTrue);
      expect(s.roundIndex, 1);
    });

    test('three first-try wins raise the level', () {
      final s = PictureChoiceSession(
        makePuzzle: sizePuzzle,
        totalRounds: 5,
        random: Random(2),
      );
      for (var i = 0; i < 3; i++) {
        s.tap(s.current.answer);
        s.next();
      }
      expect(s.difficulty.level, 2);
      expect(s.current.choices.length, 3);
    });

    test('toddler mode explores and stays at level 1', () {
      final s = session(errorless: true);
      final other = (s.current.answer + 1) % s.current.choices.length;
      expect(s.tap(other), TapOutcome.explored);
      expect(s.tap(s.current.answer), TapOutcome.correct);
      expect(s.difficulty.level, 1);
    });

    test('finishes after the set number of rounds', () {
      final s = session();
      for (var i = 0; i < 3; i++) {
        s.tap(s.current.answer);
        s.next();
      }
      expect(s.isFinished, isTrue);
    });
  });
}
