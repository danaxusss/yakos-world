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

  test('Arabic boards cover initial, medial and final forms', () async {
    final pack = await MatchPack.load('letter_match', 'ar');
    expect(pack.forms, ['initial', 'medial', 'final']);
    for (final p in pack.pairs) {
      final expected = switch (p.form) {
        'initial' => '${p.from}\u0640',
        'medial' => '\u0640${p.from}\u0640',
        'final' => '\u0640${p.from}',
        _ => fail('unknown form ${p.form} in ${p.id}'),
      };
      expect(p.to, expected, reason: p.id);
    }
    // The forms of a letter share its name and its recording.
    final ba = pack.pairs.where((p) => p.from == 'ب').toList();
    expect(ba.map((p) => p.form), ['initial', 'medial', 'final']);
    expect(ba.map((p) => p.clip).toSet(), {'ba'});
    expect(ba.map((p) => p.say).toSet(), hasLength(1));
  });

  test('a board takes one form and never shows a letter twice', () async {
    final pack = await MatchPack.load('letter_match', 'ar');
    for (final form in pack.forms) {
      for (var seed = 0; seed < 20; seed++) {
        final s = MatchSession(
          pairs: pack.pairs,
          count: 4,
          form: form,
          random: Random(seed),
        );
        expect(s.sources, hasLength(4));
        expect(s.sources.every((p) => p.form == form), isTrue);
        expect(s.sources.map((p) => p.from).toSet(), hasLength(4));
      }
    }
    // Without a form, the same letter still never appears twice.
    for (var seed = 0; seed < 20; seed++) {
      final s = MatchSession(pairs: pack.pairs, count: 4, random: Random(seed));
      expect(s.sources.map((p) => p.from).toSet(), hasLength(4));
    }
  });

  test('English and French packs have a single board', () async {
    for (final lang in ['en', 'fr']) {
      final pack = await MatchPack.load('letter_match', lang);
      expect(pack.forms, isEmpty);
      expect(pack.pairs.first.clip, pack.pairs.first.id);
    }
  });
}
