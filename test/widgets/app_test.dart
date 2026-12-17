import 'dart:math';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yakos_world/activities/tap_choice/letter_sounds_screen.dart';
import 'package:yakos_world/app/app_services.dart';
import 'package:yakos_world/app/yakos_app.dart';
import 'package:yakos_world/audio/voice.dart';
import 'package:yakos_world/data/app_database.dart';
import 'package:yakos_world/screens/home_screen.dart';
import 'package:yakos_world/screens/parent_area_screen.dart';
import 'package:yakos_world/widgets/big_round_button.dart';

Future<(AppDatabase, RecordingVoice, AppSettings)> pumpApp(
  WidgetTester tester, {
  String language = 'en',
}) async {
  final db = AppDatabase(NativeDatabase.memory());
  addTearDown(db.close);
  final voice = RecordingVoice();
  final settings = AppSettings(db, locale: Locale(language));
  tester.view.physicalSize = const Size(1280, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    AppServices(
      db: db,
      voice: voice,
      settings: settings,
      child: YakosApp(settings: settings),
    ),
  );
  await tester.pumpAndSettle();
  return (db, voice, settings);
}

void main() {
  for (final (language, direction) in [
    ('en', TextDirection.ltr),
    ('ar', TextDirection.rtl),
    ('fr', TextDirection.ltr),
  ]) {
    testWidgets('home screen in $language is $direction', (tester) async {
      await pumpApp(tester, language: language);
      expect(find.byType(HomeScreen), findsOneWidget);
      final context = tester.element(find.byType(HomeScreen));
      expect(Directionality.of(context), direction);
    });
  }

  testWidgets('tapping Yako speaks the greeting', (tester) async {
    final (_, voice, _) = await pumpApp(tester);
    await tester.tap(find.bySemanticsLabel("Hello! I'm Yako. Let's play!"));
    expect(voice.said, ["Hello! I'm Yako. Let's play!"]);
  });

  testWidgets('a short tap does not open the parent area', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byIcon(Icons.lock_outline));
    await tester.pumpAndSettle();
    expect(find.byType(ParentAreaScreen), findsNothing);
  });

  testWidgets('holding 3 s opens the parent area; language switches to RTL', (
    tester,
  ) async {
    final (db, _, settings) = await pumpApp(tester);
    final gesture = await tester.startGesture(
      tester.getCenter(find.byIcon(Icons.lock_outline)),
    );
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    await gesture.up();
    expect(find.byType(ParentAreaScreen), findsOneWidget);

    await tester.tap(find.text('العربية'));
    await tester.pumpAndSettle();
    expect(settings.locale, const Locale('ar'));
    expect(await db.readSetting(AppSettings.localeKey), 'ar');
    final context = tester.element(find.byType(ParentAreaScreen));
    expect(Directionality.of(context), TextDirection.rtl);
  });

  testWidgets('letter sounds speaks the instruction with big buttons', (
    tester,
  ) async {
    final (_, voice, _) = await pumpApp(tester);
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => LetterSoundsScreen(random: Random(1)),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 500));

    expect(voice.said.single, startsWith('Find the letter that says '));
    for (final button in tester.widgetList<BigRoundButton>(
      find.byType(BigRoundButton),
    )) {
      expect(button.size, greaterThanOrEqualTo(minTouchTarget));
    }

    await tester.tap(find.byIcon(Icons.volume_up_rounded));
    expect(voice.said.length, 2);

    await tester.tap(find.byIcon(Icons.home_rounded));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(LetterSoundsScreen), findsNothing);
  });
}
