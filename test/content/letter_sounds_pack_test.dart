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
}
