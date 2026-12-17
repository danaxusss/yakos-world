import 'package:flutter_test/flutter_test.dart';
import 'package:yakos_world/activities/zoo/animal_sounds_pack.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'every animal has a picture, a word and a sound in each language',
    () async {
      final pack = await AnimalSoundsPack.load();
      expect(pack.items.length, greaterThanOrEqualTo(8));
      for (final item in pack.items) {
        expect(item.picture, isNotEmpty);
        for (final lang in ['en', 'ar', 'fr']) {
          expect(item.words[lang], isNotEmpty, reason: '${item.id} $lang');
          expect(item.sounds[lang], isNotEmpty, reason: '${item.id} $lang');
        }
      }
      // Two animals with the same sound would make a round unfair.
      for (final lang in ['en', 'ar', 'fr']) {
        final sounds = pack.items.map((i) => i.sound(lang)).toList();
        expect(sounds.toSet().length, sounds.length, reason: lang);
      }
    },
  );

  test('a pack needs unique animals', () {
    Map<String, dynamic> a(String id) => {
      'id': id,
      'picture': 'x',
      'words': {'en': id},
      'sounds': {'en': id},
    };
    expect(
      () => AnimalSoundsPack.fromJson({
        'id': 'x',
        'items': [a('a'), a('a'), a('b'), a('c')],
      }),
      throwsFormatException,
    );
    final pack = AnimalSoundsPack.fromJson({
      'id': 'x',
      'items': [a('a'), a('b'), a('c'), a('d')],
    });
    expect(pack.rounds, 5);
    expect(pack.soundClip(pack.items.first), 'assets/audio/animals/a.mp3');
  });
}
