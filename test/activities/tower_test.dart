import 'dart:math';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yakos_world/activities/island_games_more.dart';
import 'package:yakos_world/activities/tower/tower.dart';
import 'package:yakos_world/activities/tower/tower_screen.dart';
import 'package:yakos_world/app/app_services.dart';
import 'package:yakos_world/audio/voice.dart';
import 'package:yakos_world/data/app_database.dart';
import 'package:yakos_world/l10n/generated/app_localizations.dart';
import 'package:yakos_world/profiles/age_band.dart';
import 'package:yakos_world/widgets/friend_game_bar.dart';

/// The optimal moves of the Tower of Hanoi for [n] discs.
List<(int, int)> hanoi(int n, int from, int to, int via) => n == 0
    ? []
    : [
        ...hanoi(n - 1, from, via, to),
        (from, to),
        ...hanoi(n - 1, via, to, from),
      ];

void main() {
  setUp(rootBundle.clear);

  test('pegs are stacked big to small', () {
    expect(pegsFrom([0, 0, 2]), [
      [2, 1],
      [],
      [3],
    ]);
    expect(canPlace(1, [3, 2]), isTrue);
    expect(canPlace(3, [2]), isFalse);
    expect(canPlace(2, []), isTrue);
  });

  test('fewest moves of the classic tower is 2^n - 1', () {
    for (final n in [1, 2, 3, 4]) {
      expect(
        fewestMoves(pegsFrom(List.filled(n, 0)), pegsFrom(List.filled(n, 2))),
        pow(2, n) - 1,
      );
    }
  });

  test('copy rounds are a few moves away and never already solved', () {
    for (final band in [AgeBand.curiousMinds, AgeBand.youngLearners]) {
      for (var seed = 0; seed < 30; seed++) {
        final s = TowerSession(band: band, random: Random(seed));
        expect(s.mode, TowerMode.copy);
        final round = towerRound(band, 0);
        expect(s.fewest, inInclusiveRange(round.minMoves, round.maxMoves));
        expect(s.discCount, round.discs);
        expect(s.isSolved, isFalse);
      }
    }
  });

  test('ages 6–8 move a 3-disc then a 4-disc tower to the star peg', () {
    final s = TowerSession(band: AgeBand.brightStars, random: Random(0));
    expect(s.totalRounds, 3);
    for (final n in [3, 3, 4]) {
      expect(s.mode, TowerMode.classic);
      expect(s.discCount, n);
      expect(s.pegs[0].length, n);
      expect(s.target[s.starPeg].length, n);
      final moves = hanoi(n, 0, s.starPeg, 1);
      for (final (i, (from, to)) in moves.indexed) {
        expect(s.tapPeg(from), TowerOutcome.lifted);
        expect(
          s.tapPeg(to),
          i == moves.length - 1 ? TowerOutcome.solved : TowerOutcome.moved,
        );
      }
      expect(s.moves, s.fewest);
      expect(s.firstTry, isTrue);
      s.next();
    }
    expect(s.isFinished, isTrue);
  });

  test('a big disc on a small one is gently refused', () {
    final s = TowerSession(band: AgeBand.brightStars, random: Random(0));
    expect(s.tapPeg(1), TowerOutcome.ignored); // empty peg
    expect(s.move(0, 2), TowerOutcome.moved); // disc 1 to peg 2
    expect(s.tapPeg(0), TowerOutcome.lifted); // disc 2
    expect(s.tapPeg(2), TowerOutcome.refused);
    expect(s.lifted, 0, reason: 'the disc stays lifted');
    expect(s.pegs[0], [3, 2]);
    expect(s.tapPeg(0), TowerOutcome.putBack);
    expect(s.lifted, isNull);
    expect(s.move(0, 2), TowerOutcome.refused);
    expect(s.firstTry, isFalse);
    expect(s.move(1, 2), TowerOutcome.ignored); // nothing to move
  });

  test('the game is in Logic Forest from ages 3–4', () {
    expect(moreLogicGames, contains(stackTheTower));
    expect(stackTheTower.minBand, AgeBand.curiousMinds);
  });

  Future<RecordingVoice> pump(
    WidgetTester tester,
    String lang,
    AgeBand band, {
    int? rounds,
    int seed = 0,
  }) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final profile = await db.addProfile(name: 'Y', ageBand: band.name);
    final settings = AppSettings(db, profiles: [profile]);
    final voice = RecordingVoice();
    tester.view.physicalSize = const Size(1100, 900);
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
          home: TowerScreen(random: Random(seed), rounds: rounds),
        ),
      ),
    );
    await tester.pump();
    return voice;
  }

  for (final lang in ['en', 'ar']) {
    testWidgets('$lang: moving the classic tower by taps finishes the game', (
      tester,
    ) async {
      final voice = await pump(tester, lang, AgeBand.brightStars, rounds: 1);
      final l10n = lookupAppLocalizations(Locale(lang));
      expect(voice.said.last, l10n.towerMoveInstruction);

      final peg0 = find.byKey(const ValueKey('peg0'));
      final peg2 = find.byKey(const ValueKey('peg2'));
      expect(tester.getSize(peg0).width, greaterThanOrEqualTo(72));
      // Pegs sit in reading order: mirrored in Arabic.
      final x0 = tester.getCenter(peg0).dx;
      final x2 = tester.getCenter(peg2).dx;
      expect(lang == 'ar' ? x0 > x2 : x0 < x2, isTrue);

      Future<void> tapPeg(int i) async {
        final rect = tester.getRect(find.byKey(ValueKey('peg$i')));
        await tester.tapAt(Offset(rect.center.dx, rect.top + 20));
        await tester.pump();
      }

      // A big disc on a small one: a gentle word, nothing moves.
      await tapPeg(0);
      await tapPeg(2);
      await tapPeg(0);
      await tapPeg(2);
      expect(voice.said.last, l10n.towerTooBig);
      await tester.pump(const Duration(seconds: 1));
      await tapPeg(0); // put the lifted disc down again

      // Back to the start: disc 1 returns to peg 0.
      await tapPeg(2);
      await tapPeg(0);
      for (final (from, to) in hanoi(3, 0, 2, 1)) {
        await tapPeg(from);
        await tapPeg(to);
      }
      expect(voice.said.last, l10n.towerBuilt);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(find.byType(PlayAgainButton), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a disc can be dragged to another peg', (tester) async {
    await pump(tester, 'fr', AgeBand.brightStars, rounds: 1);
    final disc1 = find.descendant(
      of: find.byKey(const ValueKey('peg0')),
      matching: find.byKey(const ValueKey('disc1')),
    );
    expect(disc1, findsOneWidget);
    final target = tester.getCenter(find.byKey(const ValueKey('peg1')));
    final gesture = await tester.startGesture(tester.getCenter(disc1));
    await gesture.moveBy(const Offset(20, 0));
    await tester.pump();
    await gesture.moveTo(target);
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('peg1')),
        matching: find.byKey(const ValueKey('disc1')),
      ),
      findsOneWidget,
    );
  });

  testWidgets('ages 3–4 copy the picture; a small screen does not overflow', (
    tester,
  ) async {
    final voice = await pump(tester, 'ar', AgeBand.curiousMinds, seed: 5);
    expect(
      voice.said.last,
      lookupAppLocalizations(const Locale('ar')).towerCopyInstruction,
    );
    expect(find.byKey(const ValueKey('towerGoal')), findsOneWidget);
    tester.view.physicalSize = const Size(700, 360);
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
