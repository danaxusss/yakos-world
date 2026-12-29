import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakos_world/content/letter_sounds_pack.dart';
import 'package:yakos_world/data/app_database.dart';
import 'package:yakos_world/learning/letter_sets.dart';

LetterSoundsPack pack(String language, {String activity = 'letter_sounds'}) =>
    LetterSoundsPack.fromJson(
      jsonDecode(
        File(LetterSoundsPack.assetPath(language, activity: activity))
            .readAsStringSync(),
      ) as Map<String, dynamic>,
    );

void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  Future<List<String>> play(LetterSoundsPack p, String game) async => [
    for (final l in await nextLetters(db, p, game: game)) l.id,
  ];

  for (final (language, count) in [('en', 26), ('ar', 28)]) {
    test('$language: a few games bring the whole alphabet', () async {
      final p = pack(language);
      final met = <String>{};
      for (var game = 0; game < p.setCount; game++) {
        met.addAll(await play(p, 'letter_sounds'));
      }
      expect(met, hasLength(count));
    });
  }

  test('each game has its own turn', () async {
    final p = pack('en');
    final first = await play(p, 'letter_sounds');
    expect(await play(p, 'letter_balloons'), first);
    expect(await play(p, 'letter_sounds'), isNot(first));
  });

  test('packs that do not rotate stay on a set until it is mastered', () async {
    final p = pack('en', activity: 'blending');
    expect(await play(p, 'blending'), await play(p, 'blending'));
  });
}
