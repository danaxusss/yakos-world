import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yakos_world/widgets/yako_image.dart';

void main() {
  group('yakoFrame', () {
    for (final motion in YakoMotion.values) {
      test('${motion.name} starts and ends at rest', () {
        for (final t in [0.0, 1.0]) {
          final f = yakoFrame(motion, t);
          expect(f.lift, closeTo(0, 1e-9));
          expect(f.turn, closeTo(0, 1e-9));
          expect(f.scaleX, closeTo(1, 1e-9));
          expect(f.scaleY, closeTo(1, 1e-9));
        }
      });

      test('${motion.name} stays small enough to keep Yako on screen', () {
        for (var i = 0; i <= 100; i++) {
          final f = yakoFrame(motion, i / 100);
          expect(f.lift, inInclusiveRange(0, 0.2));
          expect(f.turn.abs(), lessThan(0.1));
          expect(f.scaleX, inInclusiveRange(0.85, 1.15));
          expect(f.scaleY, inInclusiveRange(0.85, 1.15));
        }
      });
    }

    test('celebrate jumps, idle does not', () {
      expect(yakoFrame(YakoMotion.celebrate, 0.25).lift, greaterThan(0.1));
      expect(yakoFrame(YakoMotion.idle, 0.5).lift, 0);
    });
  });

  test('every pose has an image file name and a rest motion', () {
    for (final pose in YakoPose.values) {
      expect(pose.assetPath, startsWith('assets/characters/yako/'));
      expect(pose.rest, isNotNull);
    }
  });

  Widget host(YakoPose pose, {VoidCallback? onTap, bool reduce = false}) =>
      MediaQuery(
        data: MediaQueryData(disableAnimations: reduce),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: SizedBox.square(
              dimension: 100,
              child: YakoImage(pose, height: 100, onTap: onTap),
            ),
          ),
        ),
      );

  double liftOf(WidgetTester tester) => -tester
      .widgetList<Transform>(
        find.descendant(
          of: find.byType(YakoImage),
          matching: find.byType(Transform),
        ),
      )
      .first
      .transform
      .getTranslation()
      .y;

  testWidgets('Yako hops when he celebrates and settles after', (tester) async {
    await tester.pumpWidget(host(YakoPose.curious));
    await tester.pumpAndSettle();
    expect(liftOf(tester), 0);

    await tester.pumpWidget(host(YakoPose.jumping));
    await tester.pump(const Duration(milliseconds: 275));
    expect(liftOf(tester), greaterThan(10));

    await tester.pumpAndSettle();
    expect(liftOf(tester), closeTo(0, 0.01));
  });

  testWidgets('tapping Yako gives feedback and calls onTap', (tester) async {
    var taps = 0;
    await tester.pumpWidget(host(YakoPose.happy, onTap: () => taps++));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(YakoImage));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(taps, 1);
    expect(liftOf(tester), greaterThan(3));
    await tester.pumpAndSettle();
  });

  testWidgets('no motion when the platform asks for reduced motion', (
    tester,
  ) async {
    await tester.pumpWidget(host(YakoPose.jumping, reduce: true));
    await tester.pump(const Duration(milliseconds: 275));
    expect(liftOf(tester), 0);
    expect(tester.hasRunningAnimations, isFalse);
  });
}
