import 'package:flutter_test/flutter_test.dart';
import 'package:yakos_world/activities/tracing/tracing.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final (language, count) in [('en', 26), ('fr', 31), ('ar', 28)]) {
    test('$language letter tracing pack loads with $count letters', () async {
      final pack = await TracePack.load(language);
      expect(pack.id, 'tracing_letters_$language');
      expect(pack.items, hasLength(count));
      expect(pack.items.map((i) => i.id).toSet(), hasLength(count));
      for (final item in pack.items) {
        expect(item.say, isNotEmpty, reason: item.id);
        expect(item.strokes, isNotEmpty, reason: item.id);
      }
    });
  }

  test('Arabic letters are Arabic script, body stroke first', () async {
    final pack = await TracePack.load('ar');
    for (final item in pack.items) {
      expect(
        item.glyph,
        matches(RegExp(r'^[\u0621-\u064A]$')),
        reason: item.id,
      );
      // The first stroke is the letter body, longer than any dot.
      expect(item.strokes.first.length, greaterThan(2), reason: item.id);
    }
  });
}
