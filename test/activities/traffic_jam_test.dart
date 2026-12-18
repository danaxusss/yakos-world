import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yakos_world/activities/traffic_jam/traffic_jam.dart';
import 'package:yakos_world/activities/traffic_jam/traffic_jam_screen.dart';
import 'package:yakos_world/app/app_services.dart';
import 'package:yakos_world/audio/voice.dart';
import 'package:yakos_world/data/app_database.dart';
import 'package:yakos_world/l10n/generated/app_localizations.dart';
import 'package:yakos_world/profiles/age_band.dart';

JamPack readPack() => JamPack.fromJson(
  jsonDecode(File('assets/content/traffic_jam/levels.json').readAsStringSync())
      as Map<String, dynamic>,
);

JamLevel levelOf(List<String> board) =>
    JamLevel.fromJson({'id': 't', 'board': board});

void main() {
  setUp(rootBundle.clear);

  test('every level is solvable in exactly its written number of moves', () {
    final pack = readPack();
    expect(pack.levels.length, greaterThanOrEqualTo(20));
    expect(pack.levels.map((l) => l.id).toSet().length, pack.levels.length);
    var previous = 0;
    for (final level in pack.levels) {
      expect(level.isSolved(level.start), isFalse, reason: level.id);
      final path = level.solve(level.start);
      expect(path, isNotNull, reason: level.id);
      expect(path!.length, level.moves, reason: level.id);
      // Easy to medium, never harder than the one before.
      expect(level.moves, inInclusiveRange(2, 16), reason: level.id);
      expect(level.moves, greaterThanOrEqualTo(previous), reason: level.id);
      previous = level.moves;

      // Playing the solution through a session frees the red car.
      final session = JamSession(level);
      for (final move in path) {
        expect(session.move(move.vehicle, move.to), isTrue);
      }
      expect(session.isSolved, isTrue);
      expect(session.hint(), isNull);
    }
  });

  test('bad level pictures are refused', () {
    expect(() => levelOf(['......']), throwsFormatException);
    // No red car.
    expect(
      () => levelOf(['aa....', '......', '......', '......', '......', '..']),
      throwsFormatException,
    );
    // Red car on the wrong row.
    expect(
      () =>
          levelOf(['RR....', '......', '......', '......', '......', '......']),
      throwsFormatException,
    );
    // A bent vehicle.
    expect(
      () =>
          levelOf(['aa....', '.a....', 'RR....', '......', '......', '......']),
      throwsFormatException,
    );
  });

  test('vehicles slide only along their axis into free cells', () {
    final level = levelOf([
      '......',
      '...a..',
      '.RRa..',
      '...bbb',
      '......',
      '......',
    ]);
    expect(level.vehicles.first.isRed, isTrue);
    final a = level.vehicles.indexWhere((v) => v.id == 'a');
    final b = level.vehicles.indexWhere((v) => v.id == 'b');
    expect(level.vehicles[a].horizontal, isFalse);
    expect(level.vehicles[b].isTruck, isTrue);
    final s = JamSession(level);
    expect(s.range(0), (min: 0, max: 1));
    expect(s.range(a), (min: 0, max: 1));
    expect(s.range(b), (min: 0, max: 3));

    expect(s.move(0, 3), isFalse); // Blocked by a.
    expect(s.move(a, 2), isFalse); // Blocked by b.
    expect(s.move(a, 1), isFalse); // Not a move.
    expect(s.moveCount, 0);
    expect(s.canUndo, isFalse);

    expect(s.hint(), (vehicle: a, to: 0));
    expect(s.move(a, 0), isTrue);
    expect(s.move(b, 0), isTrue);
    expect(s.moveCount, 2);
    expect(s.undo(), isTrue);
    expect(s.state[b], 3);
    expect(s.move(0, 4), isTrue);
    expect(s.isSolved, isTrue);
    // A solved board takes no more moves.
    expect(s.move(b, 0), isFalse);
    s.restart();
    expect(s.state, level.start);
    expect(s.moveCount, 0);
    expect(s.undo(), isFalse);
  });

  test('levels unlock one at a time and never close again', () {
    expect(unlockedAfter(0, 1, 20), 2);
    expect(unlockedAfter(0, 5, 20), 5);
    expect(unlockedAfter(4, 5, 20), 6);
    expect(unlockedAfter(19, 20, 20), 20);
  });

  for (final lang in ['en', 'ar']) {
    testWidgets('$lang: pick a puzzle, free the red car, unlock the next', (
      tester,
    ) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final profile = await db.addProfile(
        name: 'Y',
        ageBand: AgeBand.brightStars.name,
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
            home: const TrafficJamScreen(),
          ),
        ),
      );
      for (var i = 0; i < 40 && voice.said.isEmpty; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await tester.pump();
      }
      final l10n = lookupAppLocalizations(Locale(lang));
      expect(voice.said.last, l10n.trafficJamPickLevel);

      await tester.pump();
      // Later puzzles are locked: a kind word, not a failure.
      await tester.tap(find.byKey(const ValueKey('level3')));
      await tester.pump();
      expect(voice.said.last, l10n.trafficJamLocked);
      expect(find.byKey(const ValueKey('hint')), findsNothing);

      await tester.tap(find.byKey(const ValueKey('level0')));
      await tester.pumpAndSettle();
      expect(voice.said.last, l10n.trafficJamInstruction);
      for (final key in ['undo', 'restart', 'hint', 'levels']) {
        expect(
          tester.getSize(find.byKey(ValueKey(key))).width,
          greaterThanOrEqualTo(72),
        );
      }

      // The exit is on the end side: the red car's lane mirrors in Arabic.
      final red = find.byKey(const ValueKey('vehicleR'));
      final a = find.byKey(const ValueKey('vehiclea'));
      final redX = tester.getCenter(red).dx;
      final aX = tester.getCenter(a).dx;
      expect(lang == 'ar' ? redX > aX : redX < aX, isTrue);

      if (lang == 'en') {
        // Drag the blocking car up one cell, then the red car out.
        final cell = tester.getSize(a).height / 2;
        await tester.drag(a, Offset(0, -cell));
        await tester.pumpAndSettle();
        // Undo puts it back; drag it again.
        await tester.tap(find.byKey(const ValueKey('undo')));
        await tester.pumpAndSettle();
        await tester.drag(a, Offset(0, -cell));
        await tester.pumpAndSettle();
        await tester.drag(red, Offset(cell * 4, 0));
        await tester.pump();
      } else {
        // Two hints solve the first puzzle.
        await tester.tap(find.byKey(const ValueKey('hint')));
        await tester.pump(jamHintTime + const Duration(milliseconds: 300));
        await tester.tap(find.byKey(const ValueKey('hint')));
        await tester.pump(jamHintTime + const Duration(milliseconds: 300));
      }
      expect(voice.said.last, l10n.trafficJamSolved);
      await tester.pumpAndSettle();
      expect(await db.readSetting(jamUnlockedKey(profile.id)), '2');

      await tester.tap(find.byKey(const ValueKey('next')));
      await tester.pumpAndSettle();
      expect(voice.said.last, l10n.trafficJamInstruction);
      await tester.tap(find.byKey(const ValueKey('levels')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('level1')));
      await tester.pumpAndSettle();
      expect(voice.said.last, l10n.trafficJamInstruction);
    });
  }
}
