import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yakos_world/widgets/big_pointer.dart';

void main() {
  late int taps;
  setUp(() => taps = 0);

  Widget app(PointerSize size) => MaterialApp(
    builder: (context, child) => BigPointer(size: size, child: child!),
    home: Scaffold(
      body: Center(
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            onTap: () => taps++,
            child: const SizedBox.square(
              dimension: 200,
              child: ColoredBox(color: Color(0xFF00FF00)),
            ),
          ),
        ),
      ),
    ),
  );

  Offset? drawnAt(WidgetTester tester) {
    final paint = tester.widget<CustomPaint>(
      find.byKey(const ValueKey('big-pointer')),
    );
    return (paint.painter! as BigPointerPainter).position.value;
  }

  MouseCursor? cursor() =>
      RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1);

  testWidgets('replaces the system pointer, even over buttons', (tester) async {
    await tester.pumpWidget(app(PointerSize.bigger));
    final mouse = await tester.createGesture(
      kind: PointerDeviceKind.mouse,
      pointer: 1,
    );
    await mouse.addPointer(location: const Offset(5, 5));
    await tester.pump();
    expect(cursor(), SystemMouseCursors.none);

    final button = tester.getCenter(find.byType(GestureDetector).last);
    await mouse.moveTo(button);
    await tester.pump();
    expect(cursor(), SystemMouseCursors.none);
    expect(drawnAt(tester), button);

    // Clicks still reach the button, and the arrow follows a drag.
    await mouse.down(button);
    await mouse.up();
    expect(taps, 1);
    await mouse.down(button);
    await mouse.moveBy(const Offset(40, 30));
    expect(drawnAt(tester), button + const Offset(40, 30));
    await mouse.up();

    await mouse.removePointer();
    await tester.pump();
    expect(drawnAt(tester), isNull);
  });

  testWidgets('normal keeps the system pointer', (tester) async {
    await tester.pumpWidget(app(PointerSize.normal));
    final mouse = await tester.createGesture(
      kind: PointerDeviceKind.mouse,
      pointer: 1,
    );
    await mouse.addPointer(
      location: tester.getCenter(find.byType(GestureDetector).last),
    );
    await tester.pump();
    expect(cursor(), SystemMouseCursors.click);
    await mouse.removePointer();
  });

  testWidgets('a finger never shows the pointer', (tester) async {
    await tester.pumpWidget(app(PointerSize.huge));
    await tester.tap(find.byType(GestureDetector).last);
    expect(taps, 1);
    expect(drawnAt(tester), isNull);
  });
}
