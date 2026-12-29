import 'package:flutter_test/flutter_test.dart';
import 'package:yakos_world/content/letter_sounds_pack.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final language in ['en', 'ar', 'fr']) {
    test('$language pack loads and is valid', () async {
      final pack = await LetterSoundsPack.load(language);
      expect(pack.id, 'letter_sounds');
      expect(pack.template, 'tap_choice');
      expect(pack.language, language);
      expect(pack.items.length, greaterThanOrEqualTo(4));
      expect(pack.rounds, greaterThan(0));
      expect(
        pack.skillId(pack.items.first),
        startsWith('$language.letter_sound.'),
      );
    });
  }

  test('Arabic letters are Arabic script and sounds carry tashkeel', () async {
    final pack = await LetterSoundsPack.load('ar');
    final arabic = RegExp(r'^[\u0600-\u06FF]+$');
    final harakat = RegExp(r'[\u064B-\u0652]');
    for (final item in pack.items) {
      expect(item.glyph, matches(arabic), reason: item.id);
      expect(item.sound, matches(harakat), reason: item.id);
      expect(item.word, matches(harakat), reason: item.id);
    }
  });

  test('rejects duplicate ids', () {
    expect(
      () => LetterSoundsPack.fromJson({
        'id': 'x',
        'template': 'tap_choice',
        'language': 'en',
        'status': 'draft',
        'rounds': 1,
        'items': [
          {'id': 'a', 'glyph': 'a', 'sound': 'a', 'word': 'ant'},
          {'id': 'a', 'glyph': 'a', 'sound': 'a', 'word': 'ant'},
        ],
      }),
      throwsFormatException,
    );
  });

  test('rejects a missing field', () {
    expect(
      () => LetterItem.fromJson({'id': 'a', 'glyph': 'a', 'sound': 'a'}),
      throwsFormatException,
    );
  });

  for (final language in ['en', 'ar', 'fr']) {
    test('$language pack covers the whole alphabet in sets', () async {
      final pack = await LetterSoundsPack.load(language);
      final expected = {'en': 26, 'ar': 28, 'fr': 27}[language]!;
      expect(pack.items.length, expected);
      expect(pack.setCount, greaterThan(1));
      final inSets = [
        for (var i = 0; i < pack.setCount; i++) ...pack.setItems(i),
      ];
      expect(inSets.length, pack.items.length);
      expect(pack.review, 'pending native-speaker review');
    });
  }

  group('letter sets', () {
    Map<String, dynamic> json({Object? sets}) => {
      'id': 'x',
      'template': 'tap_choice',
      'language': 'en',
      'status': 'draft',
      'rounds': 1,
      'items': [
        {'id': 'a', 'glyph': 'a', 'sound': 'ah', 'word': 'ant'},
        {'id': 'b', 'glyph': 'b', 'sound': 'buh', 'word': 'ball'},
        {'id': 'c', 'glyph': 'c', 'sound': 'kuh', 'word': 'cat'},
        {'id': 'k', 'glyph': 'k', 'sound': 'kuh', 'word': 'kite'},
      ],
      'sets': ?sets,
    };

    test('a pack without sets plays every letter', () {
      final pack = LetterSoundsPack.fromJson(json());
      expect(pack.setCount, 1);
      expect(pack.setItems(0).length, 4);
      expect(pack.currentSet({}), 0);
    });

    test('sets unlock in order as letters are mastered', () {
      final pack = LetterSoundsPack.fromJson(
        json(
          sets: [
            ['a', 'c'],
            ['b', 'k'],
          ],
        ),
      );
      expect(pack.setItems(1).map((i) => i.id), ['b', 'k']);
      expect(pack.currentSet({}), 0);
      expect(pack.currentSet({'a'}), 0);
      expect(pack.currentSet({'a', 'c'}), 1);
      expect(pack.currentSet({'a', 'b', 'c', 'k'}, reviewIndex: 3), 1);
    });

    test('with a turn, sets that are not mastered play round and round', () {
      final pack = LetterSoundsPack.fromJson(
        json(
          sets: [
            ['a', 'c'],
            ['b', 'k'],
          ],
        ),
      );
      expect(
        [for (var t = 0; t < 3; t++) pack.currentSet({}, turn: t)],
        [0, 1, 0],
      );
      expect(pack.currentSet({'a', 'c'}, turn: 4), 1);
    });

    test('rejects two letters with the same sound in one set', () {
      expect(
        () => LetterSoundsPack.fromJson(
          json(
            sets: [
              ['a', 'b'],
              ['c', 'k'],
            ],
          ),
        ),
        throwsFormatException,
      );
    });

    test('rejects unknown, repeated or missing ids', () {
      for (final sets in [
        [
          ['a', 'z'],
          ['b', 'c', 'k'],
        ],
        [
          ['a', 'c'],
          ['a', 'b', 'k'],
        ],
        [
          ['a', 'c'],
        ],
      ]) {
        expect(
          () => LetterSoundsPack.fromJson(json(sets: sets)),
          throwsFormatException,
          reason: '$sets',
        );
      }
    });
  });
}
