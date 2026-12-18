import 'package:flutter_test/flutter_test.dart';
import 'package:yakos_world/activities/drag_match/drag_match.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final (language, count) in [('en', 26), ('fr', 26), ('ar', 72)]) {
    test('$language letter match has $count pairs', () async {
      final pack = await MatchPack.load('letter_match', language);
      expect(pack.pairs, hasLength(count));
      for (final p in pack.pairs) {
        expect(p.say, isNotEmpty, reason: p.id);
        if (language != 'ar') expect(p.from, p.to.toUpperCase());
      }
    });
  }

  test('Arabic: 22 initial, 22 medial and all 28 final forms', () async {
    final pack = await MatchPack.load('letter_match', 'ar');
    int count(String form) => pack.pairs.where((p) => p.form == form).length;
    expect(count('initial'), 22);
    expect(count('medial'), 22);
    expect(count('final'), 28);
  });
}
