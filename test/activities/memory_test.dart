import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:yakos_world/activities/memory/memory_pack.dart';
import 'package:yakos_world/activities/memory/memory_screen.dart';
import 'package:yakos_world/activities/memory/memory_session.dart';
import 'package:yakos_world/profiles/age_band.dart';

const items = [
  MemoryItem(id: 'sun', words: {'en': 'sun'}),
  MemoryItem(id: 'star', words: {'en': 'star'}),
  MemoryItem(id: 'moon', words: {'en': 'moon'}),
];

int partnerOf(MemorySession s, int i) =>
    [for (var j = 0; j < s.cards.length; j++) j]
        .firstWhere((j) => j != i && s.cards[j].item.id == s.cards[i].item.id);

int strangerOf(MemorySession s, int i) =>
    [for (var j = 0; j < s.cards.length; j++) j]
        .firstWhere((j) => s.cards[j].item.id != s.cards[i].item.id);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('board has two of each chosen picture', () {
    final s = MemorySession(items: items, pairs: 2, random: Random(1));
    expect(s.cards.length, 4);
    final ids = s.cards.map((c) => c.item.id).toList();
    for (final id in ids.toSet()) {
      expect(ids.where((x) => x == id).length, 2);
    }
  });

  test('a pair stays face up and finishing needs every pair', () {
    final s = MemorySession(items: items, pairs: 2, random: Random(2));
    expect(s.flip(0), FlipOutcome.first);
    expect(s.flip(0), FlipOutcome.ignored);
    expect(s.flip(partnerOf(s, 0)), FlipOutcome.match);
    expect(s.isFinished, isFalse);
    final rest = [
      for (var i = 0; i < 4; i++)
        if (!s.cards[i].matched) i,
    ];
    s.flip(rest[0]);
    expect(s.flip(rest[1]), FlipOutcome.match);
    expect(s.isFinished, isTrue);
  });

  test('different cards wait, then turn back', () {
    final s = MemorySession(items: items, pairs: 3, random: Random(3));
    s.flip(0);
    expect(s.flip(strangerOf(s, 0)), FlipOutcome.different);
    expect(s.isWaiting, isTrue);
    expect(s.flip(partnerOf(s, 0)), FlipOutcome.ignored);
    s.turnBack();
    expect(s.cards.where((c) => c.faceUp), isEmpty);
    expect(s.flips, 2);
  });

  test('board size grows with the age band', () {
    expect(AgeBand.values.map(pairsFor), [2, 3, 4, 6]);
  });

  test('every picture has an icon and a word in each language', () async {
    final pack = await MemoryPack.load();
    expect(pack.items.length, greaterThanOrEqualTo(6));
    for (final item in pack.items) {
      expect(memoryPictures, contains(item.id));
      for (final lang in ['en', 'ar', 'fr']) {
        expect(item.words[lang], isNotNull, reason: '${item.id} $lang');
      }
    }
  });
}
