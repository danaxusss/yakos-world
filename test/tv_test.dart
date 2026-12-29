import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:drift/native.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';
import 'package:yakos_world/app/app_services.dart';
import 'package:yakos_world/audio/voice.dart';
import 'package:yakos_world/data/app_database.dart';
import 'package:yakos_world/intro/logo_intro.dart';
import 'package:yakos_world/intro/video_intro.dart';
import 'package:yakos_world/l10n/generated/app_localizations.dart';
import 'package:yakos_world/parent/parent_settings.dart';
import 'package:yakos_world/parent/sleep_screen.dart';
import 'package:yakos_world/profiles/age_band.dart';
import 'package:yakos_world/screens/home_screen.dart';
import 'package:yakos_world/tv/tv_library.dart';
import 'package:yakos_world/tv/tv_player_screen.dart';
import 'package:yakos_world/tv/tv_settings_screen.dart';
import 'package:yakos_world/tv/tv_shelf_screen.dart';
import 'package:yakos_world/tv/tv_storage.dart';
import 'package:yakos_world/tv/tv_storage_io.dart';
import 'package:yakos_world/tv/tv_time.dart';

/// Keeps videos in memory; names in [broken] cannot be saved.
class MemoryTvStorage implements TvStorage {
  final Map<String, String> files = {};
  bool broken = false;

  @override
  Future<void> save(String name, XFile video) async {
    if (broken) throw const FileSystemException('disk full');
    files[name] = video.name;
  }

  @override
  Future<int> size(String name) async => 2500000;
  @override
  Future<Uint8List?> thumbnail(String name) async => null;
  @override
  Future<void> delete(String name) async => files.remove(name);
  @override
  Future<VideoPlayerController> open(String name) async =>
      VideoPlayerController.networkUrl(Uri.parse('https://test.invalid/$name'));
}

/// A video player that "plays" without a picture. What the opening does is
/// logged with "intro" in front.
class FakeVideoPlatform extends VideoPlayerPlatform {
  final List<StreamController<VideoEvent>> players = [];
  final List<String> log = [];
  bool broken = false;
  bool introBroken = false;
  int? intro;
  Duration position = Duration.zero;

  void _log(int id, String what) => log.add(id == intro ? 'intro $what' : what);

  @override
  Future<void> init() async {}
  @override
  Future<int?> createWithOptions(VideoCreationOptions options) async {
    players.add(StreamController.broadcast());
    final id = players.length - 1;
    if (options.dataSource.asset == VideoIntro.asset) intro = id;
    return id;
  }

  @override
  Stream<VideoEvent> videoEventsFor(int playerId) {
    scheduleMicrotask(() {
      if (playerId == intro ? introBroken : broken) {
        players[playerId].addError(
          PlatformException(code: 'x', message: 'bad file'),
        );
      } else {
        players[playerId].add(
          VideoEvent(
            eventType: VideoEventType.initialized,
            duration: const Duration(minutes: 20),
            size: const Size(640, 360),
          ),
        );
      }
    });
    return players[playerId].stream;
  }

  void endIntro() =>
      players[intro!].add(VideoEvent(eventType: VideoEventType.completed));

  @override
  Future<void> play(int playerId) async => _log(playerId, 'play');
  @override
  Future<void> pause(int playerId) async => _log(playerId, 'pause');
  @override
  Future<void> seekTo(int playerId, Duration to) async {
    if (playerId == intro) return;
    position = to;
    log.add('seek ${to.inSeconds}');
  }

  @override
  Future<Duration> getPosition(int playerId) async =>
      playerId == intro ? Duration.zero : position;
  @override
  Future<void> setVolume(int playerId, double volume) async =>
      _log(playerId, 'volume $volume');
  @override
  Future<void> setLooping(int playerId, bool looping) async {}
  @override
  Future<void> setPlaybackSpeed(int playerId, double speed) async {}
  @override
  Future<void> dispose(int playerId) async => _log(playerId, 'dispose');
  @override
  Widget buildViewWithOptions(VideoViewOptions options) =>
      const ColoredBox(color: Colors.blue);
}

const includedVideo = IncludedVideo(
  id: 'hello',
  asset: 'assets/videos/hello.mp4',
  picture: 'assets/videos/hello.jpg',
  titles: {'en': 'Hello', 'ar': 'مرحبا', 'fr': 'Bonjour'},
);

void main() {
  late AppDatabase db;
  late MemoryTvStorage storage;
  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    storage = MemoryTvStorage();
  });
  tearDown(() => db.close());

  group('library', () {
    test('adds, renames, removes and remembers videos', () async {
      final tv = await TvLibrary.load(db, storage: storage);
      final failed = await tv.add([
        XFile('/x/my_first_film.MP4'),
        XFile('/x/letter.pdf'),
      ]);
      expect(failed, ['letter.pdf']);
      final video = tv.added.single;
      expect(video.title, 'my first film');
      expect(video.file, endsWith('.mp4'));
      expect(storage.files.keys, [video.file]);

      await tv.rename(video, '  Eid  ');
      await tv.rename(tv.added.single, '   ');
      await tv.savePosition(video, const Duration(seconds: 90));
      final again = await TvLibrary.load(db, storage: storage);
      expect(again.added.single.title, 'Eid');
      expect(again.added.single.bytes, 2500000);
      expect(again.positionOf(video), const Duration(seconds: 90));

      await again.remove(again.added.single);
      expect(storage.files, isEmpty);
      expect(again.positionOf(video), Duration.zero);
      expect((await TvLibrary.load(db, storage: storage)).added, isEmpty);
    });

    test('a full disk reports the file and adds nothing', () async {
      final tv = TvLibrary(db, storage: storage..broken = true);
      expect(await tv.add([XFile('/x/a.mp4')]), ['a.mp4']);
      expect(tv.added, isEmpty);
    });

    test('included videos can be hidden', () async {
      final tv = TvLibrary(db, storage: storage, included: [includedVideo]);
      expect(tv.shelf, [includedVideo]);
      await tv.setHidden(includedVideo, true);
      expect(tv.shelf, isEmpty);
      await tv.setHidden(includedVideo, false);
      expect(tv.shelf, [includedVideo]);
    });

    test('every included video has its files and three titles', () {
      final text = File(TvLibrary.manifestPath).readAsStringSync();
      for (final video in TvLibrary.parseManifest(text)) {
        expect(video.titles.keys, containsAll(['en', 'ar', 'fr']));
        for (final file in [video.asset, video.picture]) {
          expect(
            file.startsWith('assets/videos/testing/'),
            video.testing,
            reason: file,
          );
          if (!video.testing) {
            expect(File(file).existsSync(), isTrue, reason: file);
          }
        }
      }
      expect(File(VideoIntro.asset).existsSync(), isTrue);
    });

    test('a video waiting for permission shows only when it is bundled', () {
      const waiting = IncludedVideo(
        id: 'waiting',
        asset: 'assets/videos/testing/waiting.mp4',
        picture: 'assets/videos/testing/waiting.jpg',
        titles: {'en': 'Waiting'},
        testing: true,
      );
      const videos = [includedVideo, waiting];
      expect(TvLibrary.bundled(videos, {}), [includedVideo]);
      expect(TvLibrary.bundled(videos, {waiting.asset}), videos);
    });

    test('files are copied into the app and the original stays', () async {
      final dir = await Directory.systemTemp.createTemp('tv');
      addTearDown(() => dir.delete(recursive: true));
      final original = File('${dir.path}/film.mp4')..writeAsStringSync('film');
      final files = FileTvStorage(root: Directory('${dir.path}/app'));
      await files.save('v1.mp4', XFile(original.path));
      expect(await files.size('v1.mp4'), 4);
      expect(original.existsSync(), isTrue);
      await expectLater(
        files.save('v2.mp4', XFile('${dir.path}/missing.mp4')),
        throwsA(isA<FileSystemException>()),
      );
      expect(Directory('${dir.path}/app').listSync(), hasLength(1));
      await files.delete('v1.mp4');
      await files.delete('v1.mp4');
      expect(Directory('${dir.path}/app').listSync(), isEmpty);
    });
  });

  group('watch time', () {
    test('limits follow age or the parent and are saved', () async {
      final s = await ParentSettings.load(db);
      expect(s.tv, isTrue);
      expect(s.tvLimitFor(AgeBand.littleExplorers), Duration(minutes: 10));
      expect(s.tvLimitFor(AgeBand.brightStars), Duration(minutes: 15));
      await s.setTv(false);
      await s.setTvLimit(45);
      final again = await ParentSettings.load(db);
      expect(again.tv, isFalse);
      expect(again.tvLimitFor(AgeBand.littleExplorers), Duration(minutes: 45));
      await again.setTvLimit(0);
      expect(again.tvLimitFor(AgeBand.brightStars), isNull);
    });

    test('counts per child and day, and starts again tomorrow', () async {
      final child = await db.addProfile(name: 'Y', ageBand: 'curiousMinds');
      final settings = AppSettings(db, profiles: [child]);
      await settings.parent.setTvLimit(5);
      var now = DateTime(2027, 1, 1, 12);
      await withClock(Clock(() => now), () async {
        final time = TvTime(db, settings);
        await time.load();
        await time.watched(const Duration(minutes: 4));
        expect(time.isTimeUp, isFalse);
        await time.watched(const Duration(minutes: 1));
        expect(time.isTimeUp, isTrue);
        expect((await db.playDay(child.id, '2027-01-01'))!.tvSeconds, 300);

        final later = TvTime(db, settings);
        await later.load();
        expect(later.isTimeUp, isTrue);
        now = DateTime(2027, 1, 2, 9);
        await later.load();
        expect(later.isTimeUp, isFalse);
        time.dispose();
        later.dispose();
      });
    });

    test('a version 3 database gains the TV time', () async {
      await db.close();
      db = AppDatabase(
        NativeDatabase.memory(
          setup: (raw) {
            raw.execute(
              'CREATE TABLE profiles (id INTEGER NOT NULL PRIMARY KEY '
              'AUTOINCREMENT, name TEXT NOT NULL, age_band TEXT NOT NULL, '
              'avatar INTEGER NOT NULL DEFAULT 0, '
              'created_at INTEGER NOT NULL DEFAULT 0)',
            );
            raw.execute(
              'CREATE TABLE play_days (profile_id INTEGER NOT NULL '
              'REFERENCES profiles (id) ON DELETE CASCADE, day TEXT NOT NULL, '
              'seconds INTEGER NOT NULL DEFAULT 0, '
              'extra_seconds INTEGER NOT NULL DEFAULT 0, '
              'PRIMARY KEY (profile_id, day))',
            );
            raw.execute(
              "INSERT INTO profiles (name, age_band) VALUES ('Y', 'a')",
            );
            raw.execute(
              "INSERT INTO play_days (profile_id, day, seconds) "
              "VALUES (1, '2027-01-01', 60)",
            );
            raw.execute('PRAGMA user_version = 3');
          },
        ),
      );
      await db.addTvSeconds(1, '2027-01-01', 30);
      final day = await db.playDay(1, '2027-01-01');
      expect((day!.seconds, day.tvSeconds), (60, 30));
    });
  });

  group('screens', () {
    late FakeVideoPlatform platform;
    late AppSettings settings;
    late TvLibrary tv;
    late RecordingVoice voice;

    Future<void> pump(
      WidgetTester tester,
      Widget home, {
      String language = 'en',
      TransitionBuilder? builder,
    }) async {
      rootBundle.clear();
      platform = FakeVideoPlatform();
      VideoPlayerPlatform.instance = platform;
      voice = RecordingVoice();
      final child = await db.addProfile(name: 'Y', ageBand: 'curiousMinds');
      settings = AppSettings(db, profiles: [child]);
      tv = TvLibrary(db, storage: storage);
      await tv.add([XFile('/x/film.mp4')]);
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        AppServices(
          db: db,
          voice: voice,
          settings: settings,
          tv: tv,
          child: MaterialApp(
            locale: Locale(language),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: builder,
            home: home,
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    }

    Future<void> settle(WidgetTester tester) async {
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 300));
      }
    }

    /// Taps the video, and the opening away if it comes first.
    Future<void> openVideo(WidgetTester tester) async {
      await tester.tap(find.byKey(ValueKey('tv_${tv.added.single.id}')));
      await settle(tester);
      if (find.byType(VideoIntro).evaluate().isEmpty) return;
      expect(platform.log, isNot(contains('play')));
      await tester.tap(find.byType(VideoIntro));
      await settle(tester);
    }

    for (final language in ['en', 'ar']) {
      testWidgets('$language: pick, watch, pause and leave', (tester) async {
        await pump(tester, const TvShelfScreen(), language: language);
        final l10n = lookupAppLocalizations(Locale(language));
        expect(voice.said, [l10n.tvPick]);

        await openVideo(tester);
        expect(find.byType(TvPlayerScreen), findsOneWidget);
        expect(platform.log, containsAllInOrder(['volume 1.0', 'play']));

        // The buttons hide while watching and come back with a tap.
        await tester.pump(const Duration(seconds: 4));
        final button = find.byKey(const ValueKey('tv_play_pause'));
        expect(button, findsNothing);
        await tester.tapAt(const Offset(640, 400));
        await tester.pump();
        await tester.tap(button);
        await tester.pump();
        expect(platform.log.last, 'pause');

        platform.position = const Duration(seconds: 42);
        await tester.tap(button);
        await tester.pump(const Duration(seconds: 1));
        await tester.pump();
        await tester.tap(find.byIcon(Icons.arrow_back_rounded));
        await settle(tester);
        expect(find.byType(TvPlayerScreen), findsNothing);
        expect(tv.positionOf(tv.added.single).inSeconds, 42);

        // Next time it goes on from there.
        await openVideo(tester);
        expect(platform.log, contains('seek 42'));
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 5));
      });
    }

    testWidgets("the opening plays before a parent's video", (tester) async {
      await pump(tester, const TvShelfScreen());
      await tester.tap(find.byKey(ValueKey('tv_${tv.added.single.id}')));
      await settle(tester);
      expect(find.byType(VideoIntro), findsOneWidget);
      expect(platform.log, contains('intro play'));
      expect(platform.log, isNot(contains('play')));
      platform.endIntro();
      await settle(tester);
      expect(find.byType(VideoIntro), findsNothing);
      expect(platform.log, contains('play'));
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('no opening before an included video', (tester) async {
      await pump(tester, const SizedBox());
      await tester.pumpWidget(
        AppServices(
          db: db,
          voice: voice,
          settings: settings,
          tv: tv,
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: TvPlayerScreen(
              video: includedVideo,
              time: TvTime(db, settings),
            ),
          ),
        ),
      );
      await settle(tester);
      expect(platform.intro, isNull);
      expect(platform.log, contains('play'));
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('a broken opening becomes the logo', (tester) async {
      await pump(tester, const TvShelfScreen());
      platform.introBroken = true;
      await tester.tap(find.byKey(ValueKey('tv_${tv.added.single.id}')));
      await settle(tester);
      expect(find.byType(LogoIntro), findsOneWidget);
      await tester.tap(find.byType(LogoIntro));
      await settle(tester);
      expect(find.byType(VideoIntro), findsNothing);
      expect(platform.log, contains('play'));
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('"less motion" shows the still logo instead', (tester) async {
      await pump(
        tester,
        const TvShelfScreen(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
      );
      await tester.tap(find.byKey(ValueKey('tv_${tv.added.single.id}')));
      await settle(tester);
      expect(find.byType(LogoIntro), findsOneWidget);
      expect(platform.intro, isNull);
      await tester.pump(LogoIntro.still);
      await settle(tester);
      expect(find.byType(LogoIntro), findsNothing);
      expect(platform.log, contains('play'));
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('the video stops when the TV time is up', (tester) async {
      await pump(tester, const TvShelfScreen());
      await settings.parent.setTvLimit(5);
      await openVideo(tester);
      for (var i = 0; i < 301; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      await settle(tester);
      expect(find.byType(TvPlayerScreen), findsNothing);
      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(voice.said.last, l10n.tvTimeUp);
      expect(find.byKey(ValueKey('tv_${tv.added.single.id}')), findsNothing);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('a paused video does not use up TV time', (tester) async {
      await pump(tester, const TvShelfScreen());
      await settings.parent.setTvLimit(5);
      await openVideo(tester);
      await tester.tap(find.byKey(const ValueKey('tv_play_pause')));
      for (var i = 0; i < 400; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      expect(find.byType(TvPlayerScreen), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('a broken video says so kindly', (tester) async {
      await pump(tester, const TvShelfScreen());
      platform.broken = true;
      await openVideo(tester);
      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(voice.said.last, l10n.tvCantPlay);
      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await settle(tester);
      expect(find.byType(TvPlayerScreen), findsNothing);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('the video pauses when Yako goes to sleep', (tester) async {
      final sleeping = ValueNotifier(false);
      await pump(
        tester,
        const TvShelfScreen(),
        builder: (_, child) => ValueListenableBuilder(
          valueListenable: sleeping,
          child: child,
          builder: (_, asleep, child) =>
              PlayTimeScope(sleeping: asleep, child: child!),
        ),
      );
      await openVideo(tester);
      expect(platform.log.last, 'play');
      sleeping.value = true;
      await settle(tester);
      expect(platform.log.last, 'pause');
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('home shows the TV only when it is on', (tester) async {
      await pump(tester, const HomeScreen());
      expect(find.byIcon(Icons.live_tv_rounded), findsOneWidget);
      await settings.parent.setTv(false);
      await tester.pump();
      expect(find.byIcon(Icons.live_tv_rounded), findsNothing);
      await settings.parent.setTv(true);
      await tv.remove(tv.added.single);
      await tester.pump();
      expect(find.byIcon(Icons.live_tv_rounded), findsNothing);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('a parent adds and deletes a video', (tester) async {
      await pump(
        tester,
        TvSettingsScreen(
          pickVideos: () async => [XFile('/x/eid.mp4'), XFile('/x/a.txt')],
        ),
      );
      final l10n = lookupAppLocalizations(const Locale('en'));
      await tester.tap(find.text(l10n.tvAddVideos));
      await settle(tester);
      expect(find.text('eid'), findsOneWidget);
      expect(find.text(l10n.tvAddFailed('a.txt')), findsOneWidget);
      expect(find.text(l10n.tvMegabytes(3)), findsNWidgets(2));

      await tester.tap(find.byIcon(Icons.delete_outline).last);
      await settle(tester);
      await tester.tap(find.widgetWithText(FilledButton, l10n.deleteButton));
      await settle(tester);
      expect(find.text('eid'), findsNothing);
      expect(jsonDecode((await db.readSetting(TvLibrary.addedKey))!), [
        isA<Map<String, dynamic>>(),
      ]);
      await tester.pump(const Duration(seconds: 5));
    });
  });
}
