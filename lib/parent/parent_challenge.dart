import 'dart:math';

/// The second step of the parent gate: an addition written in words, for
/// example "seven plus five". Easy for an adult, out of reach for a child who
/// cannot read yet.
class ParentChallenge {
  ParentChallenge(this.a, this.b, this.choices)
    : assert(choices.contains(a + b));

  /// A new challenge with two numbers from 2 to 9 and four answer choices.
  factory ParentChallenge.random([Random? random]) {
    final rng = random ?? Random();
    final a = 2 + rng.nextInt(8);
    final b = 2 + rng.nextInt(8);
    final answer = a + b;
    final choices = <int>{answer};
    while (choices.length < 4) {
      final offset = rng.nextInt(7) - 3;
      final candidate = answer + offset;
      if (candidate >= 4 && candidate <= 18) choices.add(candidate);
    }
    final list = choices.toList()..shuffle(rng);
    return ParentChallenge(a, b, list);
  }

  final int a;
  final int b;

  /// Four different numbers, one of them the answer.
  final List<int> choices;

  int get answer => a + b;

  bool check(int choice) => choice == answer;
}
