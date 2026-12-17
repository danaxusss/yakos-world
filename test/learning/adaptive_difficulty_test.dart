import 'package:flutter_test/flutter_test.dart';
import 'package:yakos_world/learning/adaptive_difficulty.dart';

void main() {
  test('starts at level 1 with 2 choices', () {
    const d = AdaptiveDifficulty();
    expect(d.level, 1);
    expect(d.choices, 2);
  });

  test('goes up after 3 wins in a row', () {
    var d = const AdaptiveDifficulty();
    d = d.afterRound(win: true).afterRound(win: true);
    expect(d.level, 1);
    d = d.afterRound(win: true);
    expect(d.level, 2);
    expect(d.winStreak, 0);
  });

  test('a struggle resets the win streak', () {
    final d = const AdaptiveDifficulty()
        .afterRound(win: true)
        .afterRound(win: true)
        .afterRound(win: false)
        .afterRound(win: true);
    expect(d.level, 1);
    expect(d.winStreak, 1);
  });

  test('goes down after 2 struggles in a row', () {
    var d = const AdaptiveDifficulty(level: 3);
    d = d.afterRound(win: false);
    expect(d.level, 3);
    d = d.afterRound(win: false);
    expect(d.level, 2);
  });

  test('stays within 1 and 3', () {
    var d = const AdaptiveDifficulty();
    for (var i = 0; i < 4; i++) {
      d = d.afterRound(win: false);
    }
    expect(d.level, 1);
    for (var i = 0; i < 12; i++) {
      d = d.afterRound(win: true);
    }
    expect(d.level, 3);
    expect(d.choices, 4);
  });
}
