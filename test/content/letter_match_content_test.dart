import 'package:flutter_test/flutter_test.dart';
import 'package:yakos_world/activities/drag_match/drag_match.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final (language, count) in [('en', 26), ('fr', 26), ('ar', 22)]) {
    test('$language letter match covers $count letters', () async {
      final pack = await MatchPack.load('letter_match', language);
      expect(pack.pairs, hasLength(count));
      for (final p in pack.pairs) {
        expect(p.say, isNotEmpty, reason: p.id);
        if (language != 'ar') expect(p.from, p.to.toUpperCase());
      }
    });
  }
}
