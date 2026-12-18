import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yakos_world/activities/counting/fish_pond.dart';

void main() {
  test('fish colours are fixed for a round', () {
    expect(fishColorsFor(6, 42), fishColorsFor(6, 42));
    expect(fishColorsFor(6, 42), hasLength(6));
    expect(fishColorsFor(6, 42).every(fishPalette.contains), isTrue);
  });

  testWidgets('fish keep their colours while they swim', (tester) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: SizedBox(
          width: 600,
          height: 300,
          child: FishPond(count: 4, seed: 7),
        ),
      ),
    );
    List<Color> colours() => [
      for (final f in tester.widgetList<Fish>(find.byType(Fish))) f.color,
    ];
    final first = colours();
    expect(first, fishColorsFor(4, 7));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 60));
      expect(colours(), first);
    }
  });
}
