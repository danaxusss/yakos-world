import 'package:flutter_test/flutter_test.dart';
import 'package:yakos_world/activities/music/sound_pad_pack.dart';
import 'package:yakos_world/content/colors_pack.dart';
import 'package:yakos_world/audio/synth.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the music pad pack loads with bars low to high', () async {
    final pack = await SoundPadPack.load();
    expect(pack.bars.length, 8);
    final freqs = pack.bars.map((b) => Synth.frequency(b.note)).toList();
    for (var i = 1; i < freqs.length; i++) {
      expect(freqs[i], greaterThan(freqs[i - 1]));
    }
    expect(pack.pads.map((p) => p.id), containsAll(['drum', 'bell', 'shaker']));
  });

  test('bad packs are rejected', () {
    Map<String, dynamic> bar(String id, [String note = 'C5']) => {
      'id': id,
      'note': note,
      'color': '#112233',
    };
    expect(
      () => SoundPadPack.fromJson({
        'id': 'x',
        'bars': [bar('a'), bar('a'), bar('b')],
      }),
      throwsFormatException,
    );
    expect(
      () => SoundPadPack.fromJson({
        'id': 'x',
        'bars': [bar('a'), bar('b'), bar('c', 'Z9')],
      }),
      throwsFormatException,
    );
    expect(() => parseHexColor('red'), throwsFormatException);
    expect(parseHexColor('#FF0000').toARGB32(), 0xFFFF0000);
  });
}
