import 'package:flutter_test/flutter_test.dart';
import 'package:yakos_world/content/letter_sounds_pack.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('English blending: three-sound words, said sound by sound', () async {
    final pack = await LetterSoundsPack.load('en', activity: 'blending');
    expect(pack.review, 'pending native-speaker review');
    expect(pack.skillId(pack.items.first), 'en.blend.sat');
    expect(pack.setCount, greaterThan(1));
    for (final item in pack.items) {
      expect(item.glyph, matches(RegExp(r'^[a-z]{3}$')), reason: item.id);
      expect(item.sound.split(', '), hasLength(3), reason: item.id);
      expect(item.word, item.glyph, reason: item.id);
    }
  });

  test('French syllables: each word starts with its syllable', () async {
    final pack = await LetterSoundsPack.load('fr', activity: 'syllables');
    expect(pack.review, 'pending native-speaker review');
    expect(pack.skillId(pack.items.first), 'fr.syllable.ma');
    for (final item in pack.items) {
      expect(item.glyph, matches(RegExp(r'^[a-z][aeiou]$')), reason: item.id);
      expect(item.word, startsWith(item.glyph), reason: item.id);
    }
  });

  test('English sight words: every word has an example phrase', () async {
    final pack = await LetterSoundsPack.load('en', activity: 'sight_words');
    expect(pack.review, 'pending native-speaker review');
    expect(pack.skillId(pack.items.first), 'en.sight_word.the');
    for (final item in pack.items) {
      expect(item.sound, item.glyph, reason: item.id);
      expect(item.word.split(' ').length, greaterThan(1), reason: item.id);
    }
  });
}
