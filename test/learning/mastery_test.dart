import 'package:flutter_test/flutter_test.dart';
import 'package:yakos_world/learning/mastery.dart';

void main() {
  test('mastered after 3 sessions at 80% or more', () {
    expect(
      isMastered(const [
        SessionScore(correct: 4, total: 5),
        SessionScore(correct: 5, total: 5),
        SessionScore(correct: 8, total: 10),
      ]),
      isTrue,
    );
  });

  test('not mastered with only 2 good sessions', () {
    expect(
      isMastered(const [
        SessionScore(correct: 5, total: 5),
        SessionScore(correct: 3, total: 5),
        SessionScore(correct: 5, total: 5),
      ]),
      isFalse,
    );
  });

  test('empty sessions do not count', () {
    expect(
      isMastered(const [
        SessionScore(correct: 0, total: 0),
        SessionScore(correct: 0, total: 0),
        SessionScore(correct: 0, total: 0),
      ]),
      isFalse,
    );
  });
}
