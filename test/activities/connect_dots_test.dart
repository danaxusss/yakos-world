import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yakos_world/activities/connect_dots/connect_dots.dart';
import 'package:yakos_world/activities/connect_dots/connect_dots_screen.dart';
import 'package:yakos_world/activities/island_games_more.dart';
import 'package:yakos_world/app/app_services.dart';
import 'package:yakos_world/audio/voice.dart';
import 'package:yakos_world/data/app_database.dart';
import 'package:yakos_world/l10n/generated/app_localizations.dart';
import 'package:yakos_world/profiles/age_band.dart';
import 'package:yakos_world/widgets/friend_game_bar.dart';

DotsPack readPack() => DotsPack.fromJson(
  jsonDecode(File(DotsPack.assetPath).readAsStringSync())
      as Map<String, dynamic>,
);

void main() {
  setUp(rootBundle.clear);

  group('pictures', () {
    final pack = readPack();

    test('has the six pictures, each with a word in every language', () {
      expect(pack.pictures.map((p) => p.id).toSet(), {
        'star',
        'camel',
        'moon',
        'house',
        'fish',
        'boat',
      });
      for (final p in pack.pictures) {
        for (final lang in ['en', 'ar', 'fr']) {
          expect(p.said[lang], isNotEmpty, reason: '${p.id} $lang');
        }
      }
    });

    test('dot counts grow with the age band: 5–7, 8–10, 12–15', () {
      const ranges = {
        DotsLevel.easy: (5, 7),
        DotsLevel.medium: (8, 10),
        DotsLevel.hard: (12, 15),
      };
      for (final p in pack.pictures) {
        for (final MapEntry(key: level, value: (lo, hi)) in ranges.entries) {
          expect(
            p.dots(level).length,
            inInclusiveRange(lo, hi),
            reason: '${p.id} ${level.name}',
          );
        }
      }
    });

    test('dots are far enough apart to tap one at a time', () {
      const minGap = {
        DotsLevel.easy: 0.149,
        DotsLevel.medium: 0.099,
        DotsLevel.hard: 0.099,
      };
      for (final p in pack.pictures) {
        for (final level in DotsLevel.values) {
          final dots = p.dots(level);
          for (var i = 0; i < dots.length; i++) {
            for (var j = i + 1; j < dots.length; j++) {
              expect(
                (dots[i] - dots[j]).distance,
                greaterThanOrEqualTo(minGap[level]!),
                reason: '${p.id} ${level.name} dots ${i + 1} and ${j + 1}',
              );
            }
          }
        }
      }
    });

    test('young players get big dots', () {
      expect(dotSizeFor(DotsLevel.easy), greaterThanOrEqualTo(72));
      expect(DotsLevel.forBand(AgeBand.curiousMinds), DotsLevel.easy);
      expect(DotsLevel.forBand(AgeBand.youngLearners), DotsLevel.medium);
      expect(DotsLevel.forBand(AgeBand.brightStars), DotsLevel.hard);
    });

    test('bad content is rejected', () {
      expect(
        () => DotsPicture.fromJson({
          'id': 'x',
          'color': '#FFFFFF',
          'levels': {
            'easy': [
              [0.1, 0.1],
              [2, 0.5],
              [0.3, 0.3],
            ],
          },
        }),
        throwsFormatException,
      );
    });
  });

  group('session', () {
    final pack = readPack();

    test('dots join only in order; a wrong dot is just "not yet"', () {
      final s = DotsSession(
        pack: pack,
        band: AgeBand.curiousMinds,
        totalRounds: 2,
        random: Random(1),
      );
      expect(s.nextDot, 0);
      expect(s.tap(2), DotOutcome.notYet);
      expect(s.joined, 0);
      for (var i = 0; i < s.dots.length - 1; i++) {
        expect(s.tap(i), DotOutcome.joined);
      }
      expect(s.tap(s.dots.length - 1), DotOutcome.finished);
      expect(s.isDrawn, isTrue);
      expect(s.firstTry, isFalse);
      expect(s.tap(0), DotOutcome.ignored);
      final first = s.picture.id;
      s.next();
      expect(s.picture.id, isNot(first));
      expect(s.joined, 0);
      for (var i = 0; i < s.dots.length; i++) {
        s.tap(i);
      }
      expect(s.firstTry, isTrue);
      expect(s.isFinished, isTrue);
    });

    test('a touch near the next dot counts, even near another dot', () {
      final s = DotsSession(pack: pack, band: AgeBand.brightStars);
      final next = s.dots[0];
      expect(s.dotAt(next + const Offset(0.02, 0), 0.05), 0);
      expect(s.dotAt(s.dots[3], 0.05), 3);
      expect(s.dotAt(const Offset(-5, -5), 0.05), isNull);
    });
  });

  test('the game is on Number Beach from ages 3–4', () {
    expect(moreNumberGames, contains(connectTheDots));
    expect(connectTheDots.minBand, AgeBand.curiousMinds);
  });

  for (final lang in ['en', 'ar']) {
    testWidgets('$lang: tapping every dot in order draws the pictures', (
      tester,
    ) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final profile = await db.addProfile(
        name: 'Y',
        ageBand: AgeBand.curiousMinds.name,
      );
      final settings = AppSettings(db, profiles: [profile]);
      final voice = RecordingVoice();
      tester.view.physicalSize = const Size(1000, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        AppServices(
          db: db,
          voice: voice,
          settings: settings,
          child: MaterialApp(
            locale: Locale(lang),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: ConnectDotsScreen(random: Random(2), rounds: 2),
          ),
        ),
      );
      for (var i = 0; i < 50 && voice.said.isEmpty; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await tester.pump();
      }
      final l10n = lookupAppLocalizations(Locale(lang));
      expect(voice.said.last, l10n.connectDotsInstruction);

      final twin = DotsSession(
        pack: readPack(),
        band: AgeBand.curiousMinds,
        totalRounds: 2,
        random: Random(2),
      );
      for (var round = 0; round < 2; round++) {
        final count = twin.dots.length;
        // The dots are big enough for small fingers.
        expect(
          tester.getSize(find.byKey(const ValueKey('dot0'))).width,
          greaterThanOrEqualTo(72),
        );
        // A wrong dot only wobbles: nothing is said, nothing joins.
        final said = voice.said.length;
        await tester.tap(find.byKey(ValueKey('dot${count - 1}')));
        await tester.pump();
        expect(voice.said.length, said);
        for (var i = 0; i < count; i++) {
          await tester.tap(find.byKey(ValueKey('dot$i')));
          await tester.pump();
          if (i < count - 1) expect(voice.said.last, '${i + 1}');
        }
        expect(voice.said.last, twin.picture.saidIn(lang));
        await tester.pump(const Duration(seconds: 3));
        for (var i = 0; i < count; i++) {
          twin.tap(i);
        }
        twin.next();
      }
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.byType(PlayAgainButton), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
