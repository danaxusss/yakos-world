import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yakos_world/activities/noor/recitation_session.dart';
import 'package:yakos_world/activities/noor/surah_pack.dart';
import 'package:yakos_world/activities/noor/surah_screens.dart';
import 'package:yakos_world/app/app_services.dart';
import 'package:yakos_world/audio/voice.dart';
import 'package:yakos_world/characters/friends.dart';
import 'package:yakos_world/data/app_database.dart';
import 'package:yakos_world/l10n/generated/app_localizations.dart';
import 'package:yakos_world/rewards/activity_scope.dart';
import 'package:yakos_world/rewards/celebration.dart';
import 'package:yakos_world/rewards/sticker_book.dart';

SurahPack loadPack() => SurahPack.fromJson(
  jsonDecode(File(SurahPack.assetPath).readAsStringSync())
      as Map<String, dynamic>,
);

/// Keeps the clips it was asked to play, in order.
class ClipVoice extends RecordingVoice {
  final List<String> clips = [];

  @override
  Future<void> say(Utterance utterance, {required String language}) async {
    clips.addAll(utterance.clips);
    await Future<void>.delayed(const Duration(seconds: 1));
  }
}

void main() {
  group('surah pack', () {
    final pack = loadPack();

    test('has Al-Fatiha and the last three surahs, in Warsh', () {
      expect(pack.riwaya, 'warsh');
      expect(pack.surahs.map((s) => s.number), [1, 112, 113, 114]);
      // Warsh numbering: Al-Fatiha has 7 ayat without the basmala.
      expect(pack.surahs.first.ayat.length, 7);
      expect(pack.surahs[1].ayat.length, 4);
    });

    test('keeps its source and stays pending until reviewed', () {
      expect(pack.sourceName, contains('King Fahd'));
      expect(pack.reviewed, isFalse);
    });

    test('ayah numbers run from 1 and every ayah has text', () {
      for (final s in pack.surahs) {
        expect(s.ayat.map((a) => a.number), [
          for (var i = 1; i <= s.ayat.length; i++) i,
        ]);
        for (final a in s.ayat) {
          expect(a.text.trim(), isNotEmpty);
          expect(a.wordCount, greaterThan(0));
        }
      }
    });

    test('clip paths follow surah and ayah numbers', () {
      final ikhlas = pack.surahs[1];
      expect(
        pack.ayahClip(ikhlas, ikhlas.ayat.first),
        'assets/audio/quran/warsh/112001.mp3',
      );
      expect(
        pack.echoClip(ikhlas, ikhlas.ayat.first),
        'assets/audio/quran/warsh/112001_echo.mp3',
      );
    });

    test('a pack without its source is rejected', () {
      expect(
        () => SurahPack.fromJson({'riwaya': 'warsh', 'surahs': <Object>[]}),
        throwsFormatException,
      );
    });
  });

  group('recitation session', () {
    final surah = loadPack().surahs[1];

    test('listens, pauses for repeating, then moves on', () {
      final s = RecitationSession(surah);
      expect(s.phase, RecitationPhase.idle);
      s.play();
      expect(s.phase, RecitationPhase.listening);
      s.recited();
      expect(s.phase, RecitationPhase.repeating);
      expect(s.repeated(), isFalse);
      expect(s.index, 1);
      expect(s.phase, RecitationPhase.listening);
    });

    test('finishes after the last ayah and restarts from the top', () {
      final s = RecitationSession(surah)..play(from: surah.ayat.length - 1);
      s.recited();
      expect(s.repeated(), isTrue);
      expect(s.isFinished, isTrue);
      s.play();
      expect(s.index, 0);
    });

    test('pause keeps the place; tapping an ayah jumps there', () {
      final s = RecitationSession(surah)..play();
      s.recited();
      s.pause();
      expect(s.phase, RecitationPhase.idle);
      expect(s.repeated(), isFalse);
      s.play(from: 2);
      expect(s.index, 2);
      expect(() => s.play(from: 99), throwsRangeError);
    });

    test('stars stop at the maximum', () {
      expect(SurahProgress.stars(0), 0);
      expect(SurahProgress.stars(12), SurahProgress.maxStars);
    });
  });

  testWidgets('without recitation clips, the surah is read along and the '
      'listen is counted', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final profile = await db.addProfile(name: 'Y', ageBand: 'curiousMinds');
    final settings = AppSettings(db, profiles: [profile]);
    final voice = RecordingVoice();
    final pack = loadPack();
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      AppServices(
        db: db,
        voice: voice,
        settings: settings,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ActivityScope(
            activityId: 'noor_surahs',
            friend: Friend.kiki,
            child: SurahsScreen(pack: pack, hasClip: (_) async => false),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(voice.said.first, contains('Choose a surah'));

    await tester.tap(find.byType(SurahTile).at(1));
    await tester.pumpAndSettle();
    expect(find.byType(AyahView), findsNWidgets(4));
    expect(find.textContaining('coming soon'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.play_arrow_rounded));
    await tester.pump();
    // Quran is never spoken by text-to-speech.
    expect(voice.said.where((t) => t.isEmpty), isEmpty);
    var celebrated = false;
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(seconds: 2));
      celebrated |= find.byType(CelebrationOverlay).evaluate().isNotEmpty;
    }
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
    expect(voice.said.last, contains('whole surah'));
    expect(await db.readSetting(SurahProgress.key(profile.id, 112)), '1');
    // Finishing a surah celebrates and earns the activity's sticker.
    expect(celebrated, isTrue);
    expect((await StickerBook.load(db, profile.id)).has('noor_surahs'), isTrue);
    await tester.pump(const Duration(seconds: 5));
  });

  group('recorded recitation', () {
    const base = 'assets/audio/quran/warsh';

    Future<(AppDatabase, ClipVoice)> open(
      WidgetTester tester, {
      String? setting,
    }) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final profile = await db.addProfile(name: 'Y', ageBand: 'curiousMinds');
      if (setting != null) await db.writeSetting(repeatAfterMeKey, setting);
      final voice = ClipVoice();
      final pack = loadPack();
      await tester.pumpWidget(
        AppServices(
          db: db,
          voice: voice,
          settings: AppSettings(db, profiles: [profile]),
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: RecitationScreen(
              pack: pack,
              surah: pack.surahs[1],
              hasClip: (_) async => true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return (db, voice);
    }

    Future<void> listen(WidgetTester tester, int seconds) async {
      for (var i = 0; i < seconds; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
    }

    Future<void> stop(WidgetTester tester) async {
      await tester.tap(find.byIcon(Icons.pause_rounded));
      await tester.pump(const Duration(seconds: 2));
    }

    testWidgets('basmala first, then each ayah and its echo', (tester) async {
      final (_, voice) = await open(tester);
      await tester.tap(find.byIcon(Icons.play_arrow_rounded));
      await listen(tester, 6);
      expect(voice.clips.take(5), [
        '$base/112000.mp3',
        '$base/112000_echo.mp3',
        '$base/112001.mp3',
        '$base/112001_echo.mp3',
        '$base/112002.mp3',
      ]);
      await stop(tester);
    });

    testWidgets('repeat-after-me can be turned off, and stays off', (
      tester,
    ) async {
      final (db, voice) = await open(tester);
      await tester.tap(find.byIcon(Icons.record_voice_over_rounded));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.voice_over_off_rounded), findsOneWidget);
      expect(await db.readSetting(repeatAfterMeKey), 'off');
      await tester.tap(find.byIcon(Icons.play_arrow_rounded));
      await listen(tester, 4);
      expect(voice.clips.take(3), [
        '$base/112000.mp3',
        '$base/112001.mp3',
        '$base/112002.mp3',
      ]);
      await stop(tester);
    });

    testWidgets('the saved choice is used; tapping an ayah skips the basmala', (
      tester,
    ) async {
      final (_, voice) = await open(tester, setting: 'off');
      expect(find.byIcon(Icons.voice_over_off_rounded), findsOneWidget);
      await tester.tap(find.byType(AyahView).first);
      await listen(tester, 3);
      expect(voice.clips.take(2), ['$base/112001.mp3', '$base/112002.mp3']);
      await stop(tester);
    });

    test('every line of every surah has a reciter clip and an echo', () {
      final pack = loadPack();
      for (final s in pack.surahs) {
        for (final clip in [
          pack.basmalaClip(s),
          pack.basmalaEchoClip(s),
          for (final a in s.ayat) ...[pack.ayahClip(s, a), pack.echoClip(s, a)],
        ]) {
          expect(File(clip).existsSync(), isTrue, reason: clip);
        }
      }
    });
  });
}
