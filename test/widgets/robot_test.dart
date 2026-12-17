import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yakos_world/activities/robot/robot_screen.dart';

import 'app_test.dart' show pumpApp;

Future<void> wait(WidgetTester tester, [int ms = 600]) async {
  for (var i = 0; i < ms ~/ 100; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> open(WidgetTester tester, String island, String activity) async {
  await tester.tap(find.bySemanticsLabel(island));
  await tester.pumpAndSettle();
  await tester.tap(find.bySemanticsLabel(activity));
  await wait(tester);
}

Finder palette(String move) => find.byKey(ValueKey('arrow-$move')).last;

void main() {
  setUp(rootBundle.clear);

  testWidgets('drive Bip: each arrow moves him, the star is praised', (
    tester,
  ) async {
    final (_, voice, _) = await pumpApp(tester);
    await open(tester, 'Robot Workshop', 'Drive Bip');
    expect(find.byType(RobotScreen), findsOneWidget);
    expect(voice.said.last, 'Help Bip reach the star. Tap an arrow to move.');

    final start = tester.getCenter(find.byKey(const ValueKey('bip')));
    await tester.tap(palette('right'));
    await wait(tester);
    expect(
      tester.getCenter(find.byKey(const ValueKey('bip'))).dx,
      greaterThan(start.dx),
    );
    await tester.tap(palette('right'));
    await wait(tester);
    expect(voice.said.last, 'Great job!');
    await wait(tester, 2000);
  });

  testWidgets('plan the path: a wrong row gets a gentle retry', (tester) async {
    final (_, voice, _) = await pumpApp(tester);
    await open(tester, 'Robot Workshop', "Plan Bip's path");
    expect(voice.said.last, 'Put the arrows in order, then press play.');

    await tester.tap(palette('up'));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('robotPlay')));
    await wait(tester, 1000);
    expect(voice.said.last, "Almost! Let's try again.");
    await wait(tester, 1500);

    // Tapping the arrow in the row takes it away.
    await tester.tap(find.byKey(const ValueKey('arrow-up')).first);
    await tester.pump();
    await tester.tap(palette('right'));
    await tester.tap(palette('right'));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('robotPlay')));
    await wait(tester, 1500);
    expect(voice.said.last, 'Great job!');
    await wait(tester, 2000);
  });

  testWidgets('fix the path: turning the wrong arrow gets Bip home', (
    tester,
  ) async {
    final (_, voice, _) = await pumpApp(tester);
    await open(tester, 'Robot Workshop', "Fix Bip's path");
    await tester.tap(find.byKey(const ValueKey('arrow-up')));
    await tester.pump();
    expect(find.byKey(const ValueKey('arrow-up')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('robotPlay')));
    await wait(tester, 1500);
    expect(voice.said.last, 'Great job!');
    await wait(tester, 2000);
  });

  testWidgets('arrows keep their screen direction in Arabic', (tester) async {
    await pumpApp(tester, language: 'ar');
    await open(tester, 'ورشة الروبوت', 'حرِّك بيب');
    final left = tester.getCenter(find.bySemanticsLabel('يسار'));
    final right = tester.getCenter(find.bySemanticsLabel('يمين'));
    expect(left.dx, lessThan(right.dx));
    expect(
      tester.getSize(find.byKey(const ValueKey('arrow-left'))).width,
      greaterThanOrEqualTo(72),
    );
  });
}
