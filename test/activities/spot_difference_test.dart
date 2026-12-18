import 'dart:math';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yakos_world/activities/spot_difference/spot_difference.dart';
import 'package:yakos_world/activities/spot_difference/spot_difference_screen.dart';
import 'package:yakos_world/app/app_services.dart';
import 'package:yakos_world/audio/voice.dart';
import 'package:yakos_world/data/app_database.dart';
import 'package:yakos_world/l10n/generated/app_localizations.dart';
import 'package:yakos_world/profiles/age_band.dart';
import 'package:yakos_world/widgets/friend_game_bar.dart';

void main() {
  setUp(rootBundle.clear);

  test('a round differs in exactly the listed cells, in the listed way', () {
    final random = Random(1);
    for (var n = 0; n < 300; n++) {
      final differences = 1 + n % 5;
      final r = generateSpotRound(
        random,
        columns: 4,
        rows: 4,
        differences: differences,
      );
      expect(r.cells, 16);
      expect(r.rows, 4);
      expect(r.changes, hasLength(differences));
      for (var i = 0; i < r.cells; i++) {
        final change = r.changes[i];
        if (change == null) {
          expect(r.second[i], r.first[i]);
          continue;
        }
        final a = r.first[i];
        final b = r.second[i];
        switch (change) {
          case SpotChange.missing:
            expect(b, isNull);
          case SpotChange.colour:
            expect(a.isShape, isTrue);
            expect(b!.shape, a.shape);
            expect(b.colour, isNot(a.colour));
            expect(b.colour, inInclusiveRange(0, spotColourCount - 1));
          case SpotChange.swapped:
            expect(b, isNotNull);
            expect(b, isNot(a));
            expect(b!.isShape, a.isShape);
        }
      }
    }
  });

  test('all three kinds of change appear', () {
    final random = Random(2);
    final kinds = <SpotChange>{};
    for (var n = 0; n < 50; n++) {
      kinds.addAll(
        generateSpotRound(
          random,
          columns: 3,
          rows: 3,
          differences: 3,
        ).changes.values,
      );
    }
    expect(kinds, SpotChange.values.toSet());
  });

  test('the same seed gives the same round', () {
    final a = generateSpotRound(Random(9), columns: 3, rows: 3, differences: 2);
    final b = generateSpotRound(Random(9), columns: 3, rows: 3, differences: 2);
    expect(a.first, b.first);
    expect(a.second, b.second);
    expect(a.changes, b.changes);
  });

  test('difficulty grows with the age band', () {
    for (var round = 0; round < 6; round++) {
      final young = spotLevel(AgeBand.youngLearners, round);
      final bright = spotLevel(AgeBand.brightStars, round);
      expect(young.differences, inInclusiveRange(1, 3));
      expect(bright.differences, inInclusiveRange(3, 5));
      expect(young.columns * young.rows, 9);
      expect(bright.columns * bright.rows, 16);
    }
  });

  test('taps find differences, misses wobble, rounds go on', () {
    final s = SpotSession(
      band: AgeBand.youngLearners,
      totalRounds: 2,
      random: Random(4),
    );
    final diffs = s.round.differences.toList()..sort();
    final other = List.generate(
      9,
      (i) => i,
    ).firstWhere((i) => !diffs.contains(i));
    expect(s.tap(other), SpotTap.miss);
    expect(s.misses, 1);
    expect(diffs, hasLength(1)); // Round 1 of ages 4–6: one difference.
    expect(s.tap(diffs.single), SpotTap.roundDone);
    expect(s.tap(diffs.single), SpotTap.ignored);
    expect(s.isRoundOver, isTrue);
    expect(s.finishedRounds, 1);
    expect(s.isFinished, isFalse);
    s.next();
    expect(s.roundIndex, 1);
    expect(s.found, isEmpty);
    final next = s.round.differences.toList();
    expect(next, hasLength(2));
    expect(s.tap(next[0]), SpotTap.found);
    expect(s.tap(next[0]), SpotTap.ignored);
    expect(s.tap(next[1]), SpotTap.roundDone);
    expect(s.isFinished, isTrue);
  });

  for (final (locale, size) in [
    (const Locale('en'), const Size(1280, 800)),
    (const Locale('ar'), const Size(800, 1280)),
    (const Locale('fr'), const Size(400, 800)),
  ]) {
    testWidgets('${locale.languageCode} ${size.width}x${size.height}: '
        'finding every difference finishes', (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final profile = await db.addProfile(
        name: 'Y',
        ageBand: AgeBand.brightStars.name,
      );
      final settings = AppSettings(db, profiles: [profile]);
      final voice = RecordingVoice();
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      // The same seed as the screen, to know where the differences are.
      final mirror = SpotSession(
        band: AgeBand.brightStars,
        totalRounds: 1,
        random: Random(5),
      );
      await tester.pumpWidget(
        AppServices(
          db: db,
          voice: voice,
          settings: settings,
          child: MaterialApp(
            locale: locale,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: SpotDifferenceScreen(random: Random(5), rounds: 1),
          ),
        ),
      );
      for (var i = 0; i < 20 && voice.said.isEmpty; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await tester.pump();
      }
      await tester.pumpAndSettle();
      final l10n = await AppLocalizations.delegate.load(locale);
      expect(voice.said.last, l10n.spotDiffInstruction);

      // Side by side on a wide screen, stacked on a tall one.
      final a0 = tester.getCenter(find.byKey(const ValueKey('a0')));
      final b0 = tester.getCenter(find.byKey(const ValueKey('b0')));
      if (size.width > size.height) {
        expect((a0.dy - b0.dy).abs(), lessThan(1));
      } else {
        expect(b0.dy, greaterThan(a0.dy));
      }
      // Cell 0 sits on the start side.
      final a3 = tester.getCenter(find.byKey(const ValueKey('a3')));
      if (locale.languageCode == 'ar') {
        expect(a0.dx, greaterThan(a3.dx));
      } else {
        expect(a0.dx, lessThan(a3.dx));
      }

      final diffs = mirror.round.differences.toList();
      final miss = List.generate(
        16,
        (i) => i,
      ).firstWhere((i) => !diffs.contains(i));
      await tester.tap(find.byKey(ValueKey('a$miss')));
      await tester.pump(const Duration(milliseconds: 500));
      expect(voice.said.last, l10n.spotDiffInstruction);

      // Alternate grids: a tap in either one counts.
      for (var i = 0; i < diffs.length; i++) {
        await tester.tap(
          find.byKey(ValueKey('${i.isEven ? 'a' : 'b'}${diffs[i]}')),
        );
        await tester.pump(const Duration(milliseconds: 300));
      }
      expect(voice.said.last, l10n.spotDiffAllFound);
      await tester.pump(spotRoundPause);
      await tester.pumpAndSettle();
      expect(find.byType(PlayAgainButton), findsOneWidget);
      expect(voice.said.last, l10n.celebration);
    });
  }
}
