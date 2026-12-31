import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yakos_world/app/app_services.dart';
import 'package:yakos_world/app/transitions.dart';
import 'package:yakos_world/app/yakos_app.dart';
import 'package:yakos_world/audio/sounds.dart';
import 'package:yakos_world/audio/voice.dart';
import 'package:yakos_world/characters/cast.dart';
import 'package:yakos_world/data/app_database.dart';
import 'package:yakos_world/profiles/age_band.dart';
import 'package:yakos_world/screens/parent_area_screen.dart';

void main() {
  test('every sound effect file exists', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    for (final sfx in Sfx.values) {
      for (var i = 0; i < sfx.variants; i++) {
        final path = sfx.variantPath(i);
        final data = await rootBundle.load(path);
        expect(data.lengthInBytes, greaterThan(1000), reason: path);
      }
    }
    final music = await rootBundle.load('assets/${DeviceSounds.musicAsset}');
    expect(music.lengthInBytes, greaterThan(10000));
  });

  test('switches silence effects and music, and are saved', () async {
    final saved = <String, String>{};
    final sounds = RecordingSounds(save: (k, v) async => saved[k] = v);
    sounds.play(Sfx.tap);
    sounds.startMusic();
    expect(sounds.played, [Sfx.tap]);
    expect(sounds.musicPlaying, isTrue);

    await sounds.setEffectsOn(false);
    await sounds.setMusicOn(false);
    sounds.play(Sfx.correct);
    expect(sounds.played, [Sfx.tap]);
    expect(sounds.musicPlaying, isFalse);
    expect(saved, {Sounds.effectsKey: 'false', Sounds.musicKey: 'false'});

    await sounds.setMusicOn(true);
    expect(sounds.musicPlaying, isTrue, reason: 'resumes where wanted');
    sounds.stopMusic();
    await sounds.setMusicOn(true);
    expect(sounds.musicPlaying, isFalse, reason: 'not wanted here');
  });

  test('the main sound switch silences everything', () {
    final sounds = RecordingSounds()..startMusic();
    sounds.allowed = false;
    sounds.play(Sfx.tap);
    expect(sounds.played, isEmpty);
    expect(sounds.musicPlaying, isFalse);
    sounds.allowed = true;
    expect(sounds.musicPlaying, isTrue);
  });

  Future<RecordingSounds> pumpApp(WidgetTester tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.addProfile(name: 'Yaakoub', ageBand: AgeBand.curiousMinds.name);
    final settings = AppSettings(db, profiles: await db.allProfiles());
    await settings.chooseHero(GameCharacter.yako);
    final sounds = RecordingSounds();
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      AppServices(
        db: db,
        voice: RecordingVoice(),
        settings: settings,
        sounds: sounds,
        child: YakosApp(settings: settings),
      ),
    );
    await tester.pumpAndSettle();
    return sounds;
  }

  testWidgets('music plays on the map and pauses when a screen covers it', (
    tester,
  ) async {
    final sounds = await pumpApp(tester);
    expect(sounds.musicPlaying, isTrue);

    final nav = tester.state<NavigatorState>(find.byType(Navigator));
    nav.push(MaterialPageRoute<void>(builder: (_) => const ParentAreaScreen()));
    await tester.pumpAndSettle();
    expect(sounds.musicPlaying, isFalse);

    nav.pop();
    await tester.pumpAndSettle();
    expect(sounds.musicPlaying, isTrue);
  });

  testWidgets('tapping Yako giggles', (tester) async {
    final sounds = await pumpApp(tester);
    await tester.tap(find.bySemanticsLabel("Hello! I'm Yako. Let's play!"));
    expect(sounds.played, contains(Sfx.giggle));
    await tester.pumpAndSettle();
  });

  testWidgets('the parent area turns music off', (tester) async {
    final sounds = await pumpApp(tester);
    final nav = tester.state<NavigatorState>(find.byType(Navigator));
    nav.push(MaterialPageRoute<void>(builder: (_) => const ParentAreaScreen()));
    await tester.pumpAndSettle();
    final music = find.widgetWithText(SwitchListTile, 'Background music');
    await tester.scrollUntilVisible(
      music,
      200,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(music);
    await tester.pumpAndSettle();
    expect(sounds.musicOn, isFalse);

    nav.pop();
    await tester.pumpAndSettle();
    expect(sounds.musicPlaying, isFalse);
  });

  testWidgets('opening and closing a screen whooshes', (tester) async {
    final sounds = await pumpApp(tester);
    expect(sounds.played, isNot(contains(Sfx.whoosh)));
    final nav = tester.state<NavigatorState>(find.byType(Navigator));
    nav.push(MaterialPageRoute<void>(builder: (_) => const ParentAreaScreen()));
    await tester.pump(const Duration(milliseconds: 150));
    expect(sounds.played.where((s) => s == Sfx.whoosh), hasLength(1));
    await tester.pumpAndSettle();
    nav.pop();
    await tester.pumpAndSettle();
    expect(sounds.played.where((s) => s == Sfx.whoosh), hasLength(2));
  });

  testWidgets('a new screen grows in, and only fades with reduced motion', (
    tester,
  ) async {
    Future<int> scalesDuringPush({required bool reduce}) async {
      final key = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(disableAnimations: reduce),
          child: MaterialApp(
            navigatorKey: key,
            theme: ThemeData(pageTransitionsTheme: yakoPageTransitions),
            home: const SizedBox(),
          ),
        ),
      );
      key.currentState!.push(
        MaterialPageRoute<void>(builder: (_) => const Text('island')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      final count = find
          .ancestor(
            of: find.text('island'),
            matching: find.byType(ScaleTransition),
          )
          .evaluate()
          .length;
      await tester.pumpAndSettle();
      return count;
    }

    expect(await scalesDuringPush(reduce: false), greaterThan(0));
    expect(await scalesDuringPush(reduce: true), 0);
  });
}
