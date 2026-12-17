import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:yakos_world/activities/tap_choice/tap_choice_session.dart';
import 'package:yakos_world/content/letter_sounds_pack.dart';
import 'package:yakos_world/learning/adaptive_difficulty.dart';

const items = [
  LetterItem(id: 's', glyph: 's', sound: 'sss', word: 'sun'),
  LetterItem(id: 'a', glyph: 'a', sound: 'ah', word: 'ant'),
  LetterItem(id: 't', glyph: 't', sound: 'tuh', word: 'tent'),
  LetterItem(id: 'p', glyph: 'p', sound: 'puh', word: 'pen'),
];

LetterItem wrongChoice(TapChoiceSession<LetterItem> s) =>
    s.current.choices.firstWhere((c) => c.id != s.current.target.id);

void main() {
  test('each round includes the target and the right number of choices', () {
    final s = TapChoiceSession(
      items: items,
      totalRounds: 20,
      difficulty: const AdaptiveDifficulty(level: 3),
      random: Random(1),
    );
    while (true) {
      expect(s.current.choices, contains(s.current.target));
      expect(s.current.choices.length, s.difficulty.choices);
      expect(
        s.current.choices.map((c) => c.id).toSet().length,
        s.current.choices.length,
      );
      s.tap(s.current.target);
      if (s.isFinished) break;
      s.next();
    }
  });

  test('never asks for the same letter twice in a row', () {
    final s = TapChoiceSession(
      items: items,
      totalRounds: 50,
      random: Random(7),
    );
    String? previous;
    while (!s.isFinished) {
      expect(s.current.target.id, isNot(previous));
      previous = s.current.target.id;
      s.tap(s.current.target);
      s.next();
    }
  });

  test('a wrong tap asks to try again and the round stays open', () {
    final s = TapChoiceSession(items: items, totalRounds: 3, random: Random(2));
    expect(s.tap(wrongChoice(s)), TapOutcome.tryAgain);
    expect(s.current.firstTry, isFalse);
    expect(s.isSolved, isFalse);
    expect(s.tap(s.current.target), TapOutcome.correct);
    expect(s.tap(s.current.target), TapOutcome.ignored);
  });

  test('finishes after totalRounds and every round counts', () {
    final s = TapChoiceSession(items: items, totalRounds: 3, random: Random(3));
    for (var i = 0; i < 3; i++) {
      s.tap(s.current.target);
      s.next();
    }
    expect(s.isFinished, isTrue);
    expect(s.finishedRounds.length, 3);
    expect(s.tap(items.first), TapOutcome.ignored);
  });

  test('three first-try wins raise the difficulty', () {
    final s = TapChoiceSession(items: items, totalRounds: 5, random: Random(4));
    for (var i = 0; i < 3; i++) {
      s.tap(s.current.target);
      s.next();
    }
    expect(s.difficulty.level, 2);
    expect(s.current.choices.length, 3);
  });

  test('choices are capped by the number of items', () {
    final s = TapChoiceSession(
      items: items.take(2).toList(),
      totalRounds: 1,
      difficulty: const AdaptiveDifficulty(level: 3),
      random: Random(5),
    );
    expect(s.current.choices.length, 2);
  });

  group('toddler mode (errorless)', () {
    test('another letter is explored, never "try again"', () {
      final s = TapChoiceSession(
        items: items,
        totalRounds: 3,
        errorless: true,
        random: Random(8),
      );
      expect(s.tap(wrongChoice(s)), TapOutcome.explored);
      expect(s.isSolved, isFalse);
      expect(s.tap(s.current.target), TapOutcome.correct);
    });

    test('always 2 choices and the level never changes', () {
      final s = TapChoiceSession(
        items: items,
        totalRounds: 6,
        difficulty: const AdaptiveDifficulty(level: 3),
        errorless: true,
        random: Random(9),
      );
      while (true) {
        expect(s.current.choices.length, 2);
        s.tap(s.current.target);
        if (s.isFinished) break;
        s.next();
      }
      expect(s.difficulty.level, 1);
    });
  });
}
