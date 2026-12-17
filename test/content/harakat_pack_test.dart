import 'package:flutter_test/flutter_test.dart';
import 'package:yakos_world/content/letter_sounds_pack.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Arabic harakat pack: every letter with fatha, damma, kasra', () async {
    final pack = await LetterSoundsPack.load('ar', activity: 'harakat');
    expect(pack.id, 'harakat');
    expect(pack.language, 'ar');
    expect(pack.review, 'pending native-speaker review');
    expect(pack.skillId(pack.items.first), 'ar.haraka.alif_a');
    expect(pack.soundClip(pack.items.first), contains('/ar/harakat/'));

    final shortVowel = RegExp('^[\u0621-\u064A][\u064E\u064F\u0650]\$');
    final harakat = RegExp(r'[\u064B-\u0652]');
    for (final item in pack.items) {
      expect(item.glyph, matches(shortVowel), reason: item.id);
      expect(item.sound, item.glyph, reason: item.id);
      expect(item.word, startsWith(item.glyph), reason: item.id);
      expect(item.word, matches(harakat), reason: item.id);
    }
    // 28 letters, three harakat each (no common word starts with يِ).
    expect(pack.items.length, 83);
    expect(pack.setCount, 14);
  });
}
