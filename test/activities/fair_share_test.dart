import 'dart:math';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yakos_world/activities/fair_share/fair_share.dart';
import 'package:yakos_world/activities/fair_share/fair_share_screen.dart';
import 'package:yakos_world/activities/island_games_more.dart';
import 'package:yakos_world/app/app_services.dart';
import 'package:yakos_world/audio/voice.dart';
import 'package:yakos_world/data/app_database.dart';
import 'package:yakos_world/l10n/generated/app_localizations.dart';
import 'package:yakos_world/profiles/age_band.dart';
import 'package:yakos_world/widgets/friend_game_bar.dart';

/// Deals the dates out fairly, one per plate in turn.
void shareFairly(FairShareSession s) {
  var plate = 0;
  while (s.onTray > 0) {
    s.give(plate);
    plate = (plate + 1) % s.plateCount;
  }
}

void main() {
  // A cached asset future from an earlier test never completes in the next
  // test's fake clock.
  setUp(rootBundle.clear);

  group('rounds', () {
    test('ages 4–6 share an even total of 2–8 between two plates', () {
      for (final r in fairShareRounds(AgeBand.youngLearners)) {
        expect(r.plates, 2);
        expect(r.total, inInclusiveRange(2, 8));
        expect(r.total.isEven, isTrue);
      }
    });

    test('ages 6–8 use 2–3 plates and totals up to 12 that split evenly', () {
      final rounds = fairShareRounds(AgeBand.brightStars);
      expect(rounds.map((r) => r.plates).toSet(), {2, 3});
      for (final r in rounds) {
        expect(r.total, inInclusiveRange(r.plates, 12));
        expect(r.total % r.plates, 0, reason: '$r');
      }
    });

    test('every session starts with a full tray and empty plates', () {
      for (final band in AgeBand.values) {
        for (var seed = 0; seed < 20; seed++) {
          final s = FairShareSession(band: band, random: Random(seed));
          expect(s.total % s.plateCount, 0);
          expect(s.onTray, s.total);
          expect(s.plates.every((p) => p == 0), isTrue);
        }
      }
    });

    test('the game opens at ages 4–6', () {
      expect(moreNumberGames, contains(fairShare));
      expect(fairShare.minBand, AgeBand.youngLearners);
    });
  });

  test('giving and taking back move dates between tray and plates', () {
    final s = FairShareSession(band: AgeBand.youngLearners, random: Random(0));
    expect(s.takeBack(0), ShareOutcome.ignored);
    expect(s.give(0), ShareOutcome.added);
    expect(s.give(0), ShareOutcome.added);
    expect(s.plates[0], 2);
    expect(s.onTray, s.total - 2);
    expect(s.takeBack(0), ShareOutcome.removed);
    expect(s.plates[0], 1);
    expect(s.onTray, s.total - 1);
  });

  test('unequal plates with an empty tray ask "is it fair?"', () {
    final s = FairShareSession(band: AgeBand.youngLearners, random: Random(0));
    expect(s.total, greaterThan(2));
    for (var i = 0; i < s.total - 1; i++) {
      expect(s.give(0), ShareOutcome.added);
    }
    expect(s.give(0), ShareOutcome.notFair);
    expect(s.isSolved, isFalse);
    expect(s.unequalPlates, {0, 1});
    // Tapping a plate again only asks again.
    expect(s.give(1), ShareOutcome.notFair);
    expect(s.onTray, 0);
    // Move half the dates across, one at a time. The tray empties after
    // each move, so the question comes back until the share is fair.
    for (var i = 0; i < s.share - 1; i++) {
      expect(s.takeBack(0), ShareOutcome.removed);
      expect(s.give(1), ShareOutcome.notFair);
    }
    expect(s.takeBack(0), ShareOutcome.removed);
    expect(s.give(1), ShareOutcome.fair);
    expect(s.isSolved, isTrue);
    expect(s.firstTry, isFalse);
    expect(s.give(0), ShareOutcome.ignored);
    expect(s.takeBack(0), ShareOutcome.ignored);
  });

  test('equal plates are solved only once the tray is empty', () {
    final s = FairShareSession(
      band: AgeBand.brightStars,
      totalRounds: 3,
      random: Random(4),
    );
    for (var round = 0; round < 3; round++) {
      // Plates equal but dates left: not solved yet.
      for (var p = 0; p < s.plateCount; p++) {
        expect(s.give(p), ShareOutcome.added);
      }
      expect(s.isSolved, isFalse);
      var outcome = ShareOutcome.added;
      var plate = 0;
      while (s.onTray > 0) {
        outcome = s.give(plate);
        plate = (plate + 1) % s.plateCount;
      }
      expect(outcome, ShareOutcome.fair);
      expect(s.plates, everyElement(s.share));
      expect(s.firstTry, isTrue);
      expect(s.finishedRounds, round + 1);
      s.next();
    }
    expect(s.isFinished, isTrue);
  });

  test('plate dates always fit, even when every date is on one plate', () {
    for (final capacity in [2, 6, 12]) {
      const box = Size(300, 160);
      final side = plateDateSize(box, capacity);
      final columns = (box.width / side).floor();
      final rows = (box.height / side).floor();
      expect(columns * rows, greaterThanOrEqualTo(capacity));
      expect(side, greaterThan(40));
    }
  });

  for (final lang in ['en', 'ar']) {
    testWidgets('$lang: sharing the dates fairly finishes the game', (
      tester,
    ) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final profile = await db.addProfile(
        name: 'Y',
        ageBand: AgeBand.youngLearners.name,
      );
      final settings = AppSettings(db, profiles: [profile]);
      final voice = RecordingVoice();
      tester.view.physicalSize = const Size(1280, 900);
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
            home: FairShareScreen(random: Random(3), rounds: 1),
          ),
        ),
      );
      for (var i = 0; i < 20 && voice.said.isEmpty; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await tester.pump();
      }
      final l10n = lookupAppLocalizations(Locale(lang));
      expect(voice.said.last, l10n.fairShareInstruction);

      // Same seed, same round as the screen's session.
      final twin = FairShareSession(
        band: AgeBand.youngLearners,
        random: Random(3),
      );
      expect(twin.total, greaterThan(2));
      final plate0 = find.byKey(const ValueKey('plate0'));
      final plate1 = find.byKey(const ValueKey('plate1'));
      // Tap a plate on its rim, away from the dates already on it.
      Future<void> tapPlate(Finder plate) async {
        final rect = tester.getRect(plate);
        await tester.tapAt(Offset(rect.center.dx, rect.top + 8));
        await tester.pump();
      }

      expect(tester.getSize(plate0).width, greaterThanOrEqualTo(72));
      // Plates sit in reading order: mirrored in Arabic.
      final x0 = tester.getCenter(plate0).dx;
      final x1 = tester.getCenter(plate1).dx;
      expect(lang == 'ar' ? x0 > x1 : x0 < x1, isTrue);

      // Every date on plate 0 first: not fair, never a failure screen.
      for (var i = 1; i < twin.total; i++) {
        await tapPlate(plate0);
        expect(voice.said.last, '$i');
      }
      await tapPlate(plate0);
      expect(voice.said.last, l10n.fairShareIsItFair);
      await tester.pump(const Duration(seconds: 1));

      // Move half back, then over to plate 1.
      final share = twin.total ~/ 2;
      for (var i = 0; i < share; i++) {
        await tester.tap(find.byKey(const ValueKey('plateDate0.0')));
        await tester.pump();
        await tapPlate(plate1);
      }
      expect(
        voice.said.last,
        '${l10n.fairShareEveryoneHas(share)} ${l10n.fairShareFair}',
      );
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(find.byType(PlayAgainButton), findsOneWidget);
    });
  }

  testWidgets('a phone on its side fits three full plates without overflow', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final profile = await db.addProfile(
      name: 'Y',
      ageBand: AgeBand.brightStars.name,
    );
    final settings = AppSettings(db, profiles: [profile]);
    tester.view.physicalSize = const Size(800, 380);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // Find a seed with three plates.
    var seed = 0;
    while (FairShareSession(
          band: AgeBand.brightStars,
          random: Random(seed),
        ).plateCount !=
        3) {
      seed++;
    }
    await tester.pumpWidget(
      AppServices(
        db: db,
        voice: RecordingVoice(),
        settings: settings,
        child: MaterialApp(
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: FairShareScreen(random: Random(seed)),
        ),
      ),
    );
    await tester.pump();
    final plate = find.byKey(const ValueKey('plate2'));
    expect(plate, findsOneWidget);
    // Pile every date on one plate.
    final rect = tester.getRect(plate);
    final twin = FairShareSession(
      band: AgeBand.brightStars,
      random: Random(seed),
    );
    for (var i = 0; i < twin.total; i++) {
      await tester.tapAt(Offset(rect.center.dx, rect.top + 6));
      await tester.pump();
    }
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
  });
}
