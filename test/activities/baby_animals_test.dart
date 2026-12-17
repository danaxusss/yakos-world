import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:yakos_world/activities/tap_choice/tap_choice_session.dart';
import 'package:yakos_world/activities/zoo/baby_animals.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the pack has mothers and homes in every language', () async {
    final pack = await BabyAnimalsPack.load();
    for (final kind in PairKind.values) {
      expect(
        pack.pairs.where((p) => p.kind == kind).length,
        greaterThanOrEqualTo(5),
        reason: kind.name,
      );
    }
    for (final pair in pack.pairs) {
      expect(pair.from, isNotEmpty);
      expect(pair.to, isNotEmpty);
      for (final lang in ['en', 'ar', 'fr']) {
        expect(pair.definite[lang], isNotEmpty, reason: '${pair.id} $lang');
        expect(pair.answer[lang], isNotEmpty, reason: '${pair.id} $lang');
      }
    }
  });

  test('a pack refuses duplicate ids and too few pairs of a kind', () {
    Map<String, dynamic> p(String id, String kind, String to) => {
      'id': id,
      'kind': kind,
      'from': 'x',
      'to': to,
      'the': {'en': id},
      'answer': {'en': to},
    };
    expect(
      () => BabyAnimalsPack.fromJson({
        'id': 'x',
        'pairs': [
          p('a', 'mother', '1'),
          p('a', 'mother', '2'),
          p('b', 'mother', '3'),
        ],
      }),
      throwsFormatException,
    );
    expect(
      () => BabyAnimalsPack.fromJson({
        'id': 'x',
        'pairs': [p('a', 'home', '1'), p('b', 'home', '2')],
      }),
      throwsFormatException,
    );
  });

  test('choices are of the same kind and hold the answer', () async {
    final pack = await BabyAnimalsPack.load();
    for (var seed = 0; seed < 20; seed++) {
      final s = BabyAnimalsSession(
        pairs: pack.pairs,
        totalRounds: 5,
        random: Random(seed),
      );
      final seen = <String>{};
      while (true) {
        final round = s.current;
        expect(round.choices, hasLength(3));
        expect(round.choices, contains(round.target));
        expect(round.choices.map((c) => c.kind).toSet(), {round.target.kind});
        expect(seen.add(round.target.id), isTrue, reason: 'no repeats');
        expect(s.tap(round.target), TapOutcome.correct);
        if (s.isFinished) break;
        s.next();
      }
      expect(s.finishedRounds, 5);
    }
  });

  test(
    'wrong taps: try again for older children, explore for toddlers',
    () async {
      final pack = await BabyAnimalsPack.load();
      for (final errorless in [false, true]) {
        final s = BabyAnimalsSession(
          pairs: pack.pairs,
          totalRounds: 1,
          errorless: errorless,
          choiceCount: 2,
          random: Random(3),
        );
        final wrong = s.current.choices.firstWhere(
          (c) => c != s.current.target,
        );
        expect(
          s.tap(wrong),
          errorless ? TapOutcome.explored : TapOutcome.tryAgain,
        );
        expect(s.current.firstTry, isFalse);
        expect(s.tap(s.current.target), TapOutcome.correct);
        expect(s.tap(s.current.target), TapOutcome.ignored);
        expect(s.isFinished, isTrue);
      }
    },
  );
}
