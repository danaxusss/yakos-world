import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yakos_world/activities/zoo/hiding_screen.dart';
import 'package:yakos_world/widgets/picture_art.dart';

void main() {
  for (final size in const [Size(600, 300), Size(300, 300), Size(400, 160)]) {
    testWidgets('the animal that jumps out fits its box (${size.width}x'
        '${size.height})', (tester) async {
      Widget bush(bool out) => MaterialApp(
        home: Center(
          child: SizedBox.fromSize(
            key: const ValueKey('box'),
            size: size,
            child: Bush(
              animal: 'assets/pictures/zoo/cat.png',
              shown: 0.4,
              out: out,
              rustles: 0,
              label: 'Bush',
              onTap: () {},
            ),
          ),
        ),
      );
      await tester.pumpWidget(bush(false));
      await tester.pumpWidget(bush(true));
      await tester.pumpAndSettle();
      final box = tester.getRect(find.byKey(const ValueKey('box')));
      final animal = tester.getRect(find.byType(PictureArt));
      expect(animal.top, greaterThanOrEqualTo(box.top - 0.5));
    });
  }
}
