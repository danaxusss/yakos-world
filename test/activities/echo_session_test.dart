import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:yakos_world/activities/music/echo_session.dart';
import 'package:yakos_world/profiles/age_band.dart';

void playTune(EchoSession s) {
  for (final bar in [...s.tune]) {
    s.tap(bar);
  }
}

void main() {
  const level = EchoLevel(bars: 4, startLength: 2, maxLength: 3);

  test('copying the tune finishes the round and grows the next tune', () {
    final s = EchoSession(level: level, random: Random(1));
    expect(s.tune.length, 2);
    expect(s.tap(s.tune[0]), EchoOutcome.good);
    expect(s.tap(s.tune[1]), EchoOutcome.tuneDone);
    expect(s.finishedRounds, 1);
    expect(s.tune.length, 3);
    playTune(s);
    expect(s.tune.length, 3, reason: 'capped at maxLength');
  });

  test('a wrong note starts the tune again and does not grow it', () {
    final s = EchoSession(level: level, random: Random(2));
    s.tap(s.tune[0]);
    final wrong = (s.tune[1] + 1) % level.bars;
    expect(s.tap(wrong), EchoOutcome.listenAgain);
    expect(s.progress, 0);
    playTune(s);
    expect(s.finishedRounds, 1);
    expect(s.tune.length, 2);
  });

  test('toddler mode never resets: other notes just play', () {
    final s = EchoSession(level: level, errorless: true, random: Random(3));
    final wrong = (s.expected! + 1) % level.bars;
    expect(s.tap(wrong), EchoOutcome.explored);
    expect(s.progress, 0);
    expect(s.tap(s.expected!), isNot(EchoOutcome.explored));
  });

  test('the activity ends after the last round', () {
    final s = EchoSession(level: level, totalRounds: 2, random: Random(4));
    playTune(s);
    playTune(s);
    expect(s.isFinished, isTrue);
    expect(s.expected, isNull);
    expect(s.tap(0), EchoOutcome.ignored);
  });

  test(
    'tunes use only the bars of the level and never repeat a note 3 times',
    () {
      for (var seed = 0; seed < 50; seed++) {
        final s = EchoSession(
          level: const EchoLevel(bars: 2, startLength: 6, maxLength: 6),
          random: Random(seed),
        );
        final t = s.tune;
        expect(t.every((b) => b >= 0 && b < 2), isTrue);
        for (var i = 2; i < t.length; i++) {
          expect(t[i] == t[i - 1] && t[i] == t[i - 2], isFalse);
        }
      }
    },
  );

  test('levels grow with the age band', () {
    final levels = AgeBand.values.map(EchoLevel.forBand).toList();
    for (var i = 1; i < levels.length; i++) {
      expect(levels[i].bars, greaterThanOrEqualTo(levels[i - 1].bars));
      expect(levels[i].maxLength, greaterThan(levels[i - 1].maxLength));
    }
  });
}
