import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:yakos_world/activities/art/drawing.dart';
import 'package:yakos_world/content/colors_pack.dart';

const red = Color(0xFFFF0000);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a stroke follows the finger and skips tiny moves', () {
    final d = Drawing()
      ..start(Offset.zero, color: red, width: 10)
      ..extend(const Offset(0.5, 0))
      ..extend(const Offset(10, 0))
      ..end()
      ..extend(const Offset(20, 0));
    expect(d.strokes.single.points, [Offset.zero, const Offset(10, 0)]);
  });

  test('undo removes the last stroke, and also brings back a cleared page', () {
    final d = Drawing()
      ..start(Offset.zero, color: red, width: 10)
      ..start(const Offset(5, 5), color: red, width: 10);
    d.clear();
    expect(d.isEmpty, isTrue);
    d.undo();
    expect(d.strokes.length, 2);
    d.undo();
    expect(d.strokes.length, 1);
    d.undo();
    expect(d.isEmpty, isTrue);
    expect(d.canUndo, isFalse);
    d.undo(); // Harmless.
  });

  test('clearing an empty page does nothing', () {
    final d = Drawing()..clear();
    expect(d.canUndo, isFalse);
  });

  test('every colour has a word in each language', () async {
    final pack = await ColorsPack.load();
    expect(pack.items.length, greaterThanOrEqualTo(8));
    for (final item in pack.items) {
      for (final lang in ['en', 'ar', 'fr']) {
        expect(item.words[lang], isNotEmpty, reason: '${item.id} $lang');
      }
    }
  });
}
