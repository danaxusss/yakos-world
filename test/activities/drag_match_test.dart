import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:yakos_world/activities/drag_match/drag_match.dart';
import 'package:yakos_world/profiles/age_band.dart';

const pairs = [
  MatchPair(id: 'a', from: 'A', to: 'a', say: 'a'),
  MatchPair(id: 'b', from: 'B', to: 'b', say: 'b'),
  MatchPair(id: 'c', from: 'C', to: 'c', say: 'c'),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('right drop matches; wrong drop is "not this one"', () {
    final s = MatchSession(pairs: pairs, count: 3, random: Random(1));
    expect(s.drop(pairs[0], pairs[1]), DropOutcome.notThisOne);
    expect(s.firstTry(pairs[0]), isFalse);
    expect(s.drop(pairs[0], pairs[0]), DropOutcome.matched);
    expect(s.drop(pairs[0], pairs[0]), DropOutcome.ignored);
    expect(s.isFinished, isFalse);
    s.drop(pairs[1], pairs[1]);
    s.drop(pairs[2], pairs[2]);
    expect(s.isFinished, isTrue);
    expect(s.firstTry(pairs[1]), isTrue);
  });

  test('board uses the requested number of pairs, never all aligned', () {
    for (var seed = 0; seed < 30; seed++) {
      final s = MatchSession(pairs: pairs, count: 2, random: Random(seed));
      expect(s.sources.length, 2);
      expect(
        s.targets.map((p) => p.id).toSet(),
        s.sources.map((p) => p.id).toSet(),
      );
      expect([
        for (var i = 0; i < 2; i++) s.sources[i].id == s.targets[i].id,
      ], isNot(everyElement(isTrue)));
    }
  });

  test('pairs per age band', () {
    expect(AgeBand.values.map(matchPairsFor), [2, 3, 4, 4]);
  });

  for (final lang in ['en', 'ar', 'fr']) {
    test('$lang letter match pack is valid', () async {
      final pack = await MatchPack.load('letter_match', lang);
      expect(pack.language, lang);
      expect(pack.pairs.length, greaterThanOrEqualTo(4));
      expect(pack.skillId(pack.pairs.first), startsWith('$lang.letter_match.'));
    });
  }

  test('Arabic targets are initial forms (with tatweel)', () async {
    final pack = await MatchPack.load('letter_match', 'ar');
    for (final p in pack.pairs) {
      expect(p.to, '${p.from}\u0640', reason: p.id);
    }
  });
}
