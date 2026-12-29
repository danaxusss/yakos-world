import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yakos_world/app/app_services.dart';
import 'package:yakos_world/app/yakos_app.dart';
import 'package:yakos_world/audio/sounds.dart';
import 'package:yakos_world/audio/voice.dart';
import 'package:yakos_world/data/app_database.dart';
import 'package:yakos_world/intro/logo_intro.dart';
import 'package:yakos_world/intro/logo_stage.dart';
import 'package:yakos_world/parent/kid_lock.dart';
import 'package:yakos_world/profiles/age_band.dart';
import 'package:yakos_world/screens/home_screen.dart';

void main() {
  setUp(rootBundle.clear);

  Future<(RecordingSounds, RecordingVoice)> open(
    WidgetTester tester, {
    String language = 'en',
    Size size = const Size(1280, 800),
  }) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.addProfile(name: 'Yaakoub', ageBand: AgeBand.curiousMinds.name);
    final settings = AppSettings(
      db,
      locale: Locale(language),
      profiles: await db.allProfiles(),
    );
    final sounds = RecordingSounds();
    final voice = RecordingVoice();
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      AppServices(
        db: db,
        voice: voice,
        settings: settings,
        sounds: sounds,
        child: YakosApp(settings: settings, intro: true),
      ),
    );
    // The pictures get at most this long to load.
    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pump();
    return (sounds, voice);
  }

  for (final (language, size) in const [
    ('en', Size(1280, 800)),
    ('ar', Size(390, 844)),
    ('fr', Size(844, 390)),
  ]) {
    testWidgets('$language: plays once, says the name, then opens the map', (
      tester,
    ) async {
      final (sounds, voice) = await open(
        tester,
        language: language,
        size: size,
      );
      expect(sounds.played, [Sfx.intro]);
      expect(find.byType(HomeScreen), findsNothing);
      expect(sounds.musicPlaying, isFalse);
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        expect(tester.takeException(), isNull);
      }
      expect(voice.said, hasLength(1));
      await tester.pump(LogoIntro.length);
      await tester.pumpAndSettle();
      expect(find.byType(LogoIntro), findsNothing);
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(sounds.musicPlaying, isTrue);
    });
  }

  testWidgets('a tap skips it', (tester) async {
    await open(tester);
    await tester.tap(find.byType(LogoIntro));
    await tester.pumpAndSettle();
    expect(find.byType(LogoIntro), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('with less motion the finished logo stands still', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final (sounds, _) = await open(tester);
    expect(
      tester.widget<LogoStage>(find.byType(LogoStage)).time,
      LogoStage.settled,
    );
    expect(sounds.played, isEmpty);
    await tester.pump(LogoIntro.still);
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('closing the app waves goodbye, then quits', (tester) async {
    const channel = MethodChannel(KidLock.channelName);
    final calls = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      call,
    ) async {
      calls.add(call.method);
      return null;
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      ),
    );
    final lock = KidLock(supported: true);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => LogoOutro.playAndQuit(context, lock),
            child: const Text('x'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('x'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1000));
    expect(find.byType(LogoOutro), findsOneWidget);
    expect(calls, isEmpty);
    await tester.pump(LogoOutro.length);
    await tester.pump();
    expect(calls, ['quit']);
  });

  test('every part of the logo is in the app', () {
    for (final part in LogoStage.parts) {
      expect(File(part.asset).existsSync(), isTrue, reason: part.asset);
    }
  });
}
