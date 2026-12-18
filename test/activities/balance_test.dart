import 'dart:math';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yakos_world/activities/balance/balance.dart';
import 'package:yakos_world/activities/balance/balance_screen.dart';
import 'package:yakos_world/activities/island_games_more.dart';
import 'package:yakos_world/app/app_services.dart';
import 'package:yakos_world/audio/voice.dart';
import 'package:yakos_world/data/app_database.dart';
import 'package:yakos_world/l10n/generated/app_localizations.dart';
import 'package:yakos_world/profiles/age_band.dart';
import 'package:yakos_world/widgets/friend_game_bar.dart';

/// Shelf indices that make the pan too heavy without ever being level.
List<int> heavyMoves(BalanceSession s) {
  final order = [for (var i = 0; i < s.shelf.length; i++) i]
    ..sort((a, b) => s.shelf[b].compareTo(s.shelf[a]));
  final moves = <int>[];
  var total = 0;
  for (final i in order) {
    if (total + s.shelf[i] == s.target) continue;
    moves.add(i);
    total += s.shelf[i];
    if (total > s.target) return moves;
  }
  return const [];
}

void main() {
  // A cached asset future from an earlier test never completes in the next
  // test's fake clock.
  setUp(rootBundle.clear);

  test('splitWeights makes the total from allowed parts', () {
    final random = Random(2);
    for (var i = 0; i < 200; i++) {
      final total = 2 + random.nextInt(14);
      final parts = max(2, (total / 5).ceil());
      final split = splitWeights(total, parts, 5, random);
      expect(split.length, parts);
      expect(split.reduce((a, b) => a + b), total);
      expect(split.every((w) => w >= 1 && w <= 5), isTrue);
    }
  });

  for (final band in [AgeBand.youngLearners, AgeBand.brightStars]) {
    test('${band.name}: targets and blocks in range, always solvable', () {
      final r = balanceRange(band);
      for (var seed = 0; seed < 50; seed++) {
        final s = BalanceSession(
          band: band,
          totalRounds: 5,
          random: Random(seed),
        );
        int? previous;
        while (true) {
          expect(s.target, inInclusiveRange(r.minTarget, r.maxTarget));
          expect(s.target, isNot(previous));
          expect(s.shelf.every((w) => w >= 1 && w <= r.maxBlock), isTrue);
          expect(s.solution.length, greaterThanOrEqualTo(2));
          expect(
            s.solution.map((i) => s.shelf[i]).reduce((a, b) => a + b),
            s.target,
          );
          // Playing the known solution levels the scale.
          for (final (n, i) in s.solution.indexed) {
            final outcome = s.place(i);
            expect(
              outcome,
              n == s.solution.length - 1
                  ? BalanceOutcome.balanced
                  : BalanceOutcome.placed,
            );
          }
          expect(s.isSolved, isTrue);
          expect(s.tilt, 0);
          previous = s.target;
          if (s.isFinished) break;
          s.next();
        }
        expect(s.finishedRounds, 5);
      }
    });
  }

  test('youngest bands get the easiest numbers', () {
    expect(balanceRange(AgeBand.littleExplorers).maxTarget, 6);
    expect(balanceRange(AgeBand.youngLearners).maxBlock, 3);
    expect(balanceRange(AgeBand.brightStars).maxTarget, 15);
    expect(balanceRange(AgeBand.brightStars).maxBlock, 5);
  });

  test('add, take back, tilt sign and too heavy', () {
    final s = BalanceSession(band: AgeBand.brightStars, random: Random(4));
    expect(s.tiltSign, -1, reason: 'The basket side starts down.');
    expect(s.tilt, lessThan(0));
    final moves = heavyMoves(s);
    expect(moves, isNotEmpty);
    for (final i in moves.take(moves.length - 1)) {
      expect(s.place(i), BalanceOutcome.placed);
      expect(s.tiltSign, -1);
    }
    expect(s.place(moves.last), BalanceOutcome.tooHeavy);
    expect(s.tiltSign, 1);
    expect(s.tilt, greaterThan(0));
    expect(s.firstTry, isFalse);
    expect(s.isSolved, isFalse);
    // The same block twice does nothing.
    expect(s.place(moves.last), BalanceOutcome.ignored);
    expect(s.takeBack(moves.last), isNot(BalanceOutcome.ignored));
    expect(s.isOnPan(moves.last), isFalse);
    expect(s.takeBack(moves.last), BalanceOutcome.ignored);
    for (final i in [...s.onPan]) {
      s.takeBack(i);
    }
    expect(s.panTotal, 0);
    // The solution still balances; then moves are ignored.
    for (final i in s.solution) {
      s.place(i);
    }
    expect(s.isSolved, isTrue);
    expect(s.tiltSign, 0);
    expect(s.takeBack(s.solution.first), BalanceOutcome.ignored);
  });

  test('taking a block off can level the scale', () {
    var checked = 0;
    for (var seed = 0; seed < 30; seed++) {
      final s = BalanceSession(band: AgeBand.brightStars, random: Random(seed));
      final extra = [
        for (var i = 0; i < s.shelf.length; i++)
          if (!s.solution.contains(i)) i,
      ].first;
      // The whole solution and one extra block: too heavy at the end, as
      // long as no earlier step happens to be level.
      final moves = [extra, ...s.solution];
      var total = 0;
      final levelBefore = moves.take(moves.length - 1).any((i) {
        total += s.shelf[i];
        return total == s.target;
      });
      if (levelBefore) continue;
      for (final i in moves.take(moves.length - 1)) {
        expect(s.place(i), isNot(BalanceOutcome.balanced));
      }
      expect(s.place(moves.last), BalanceOutcome.tooHeavy);
      expect(s.takeBack(extra), BalanceOutcome.balanced);
      expect(s.isSolved, isTrue);
      checked++;
    }
    expect(checked, greaterThan(5));
  });

  test('beamTilt: level at 0, leans toward the heavier side', () {
    expect(beamTilt(0), 0);
    expect(beamTilt(1), greaterThan(0));
    expect(beamTilt(-1), lessThan(0));
    expect(beamTilt(9), 1);
    expect(beamTilt(-2), -beamTilt(2));
  });

  test('the game is on Number Beach from age 4', () {
    expect(moreNumberGames, contains(balanceTheScale));
    expect(balanceTheScale.minBand, AgeBand.youngLearners);
  });

  Future<RecordingVoice> pumpGame(
    WidgetTester tester, {
    required int seed,
    String language = 'en',
  }) async {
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
          locale: Locale(language),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: BalanceScreen(random: Random(seed), rounds: 1),
        ),
      ),
    );
    for (var i = 0; i < 20 && voice.said.isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump();
    }
    return voice;
  }

  testWidgets('a round: too heavy, take back, balance, celebrate', (
    tester,
  ) async {
    final voice = await pumpGame(tester, seed: 4);
    final twin = BalanceSession(band: AgeBand.brightStars, random: Random(4));
    expect(
      voice.said.last,
      'Make the scale level! The basket weighs '
      '${twin.target}.',
    );
    expect(
      tester.getSize(find.byKey(const ValueKey('shelf0'))).width,
      greaterThanOrEqualTo(72),
    );

    // Too heavy: Jamal helps, nothing fails.
    final heavy = heavyMoves(twin);
    for (final i in heavy) {
      await tester.tap(find.byKey(ValueKey('shelf$i')));
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(voice.said.last, 'Too heavy! Take one off.');
    await tester.pump(const Duration(seconds: 1));
    final panBlock = find.byKey(ValueKey('pan${heavy.last}'));
    expect(tester.getSize(panBlock).width, greaterThanOrEqualTo(72));
    // In English the weights are on the right, and their side is down.
    final scale = tester.getRect(find.byType(BalanceScale));
    expect(tester.getCenter(panBlock).dx, greaterThan(scale.center.dx));
    for (final i in heavy) {
      await tester.tap(find.byKey(ValueKey('pan$i')));
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pumpAndSettle();
    expect(find.byKey(ValueKey('pan${heavy.first}')), findsNothing);

    // Now the right weights.
    for (final i in twin.solution) {
      await tester.tap(find.byKey(ValueKey('shelf$i')));
      await tester.pump(const Duration(milliseconds: 100));
    }
    final weights = [for (final i in twin.solution) twin.shelf[i]];
    expect(
      voice.said.last,
      weights.length == 2
          ? '${weights[0]} and ${weights[1]} make ${twin.target}!'
          : 'That makes ${twin.target}!',
    );
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.byType(PlayAgainButton), findsOneWidget);
  });

  testWidgets('Arabic mirrors the scale; the heavy side still dips', (
    tester,
  ) async {
    final voice = await pumpGame(tester, seed: 4, language: 'ar');
    final twin = BalanceSession(band: AgeBand.brightStars, random: Random(4));
    expect(voice.said.last, contains('المِيزانَ'));
    final heavy = heavyMoves(twin);
    for (final i in heavy) {
      await tester.tap(find.byKey(ValueKey('shelf$i')));
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pump(const Duration(seconds: 1));
    final scale = tester.getRect(find.byType(BalanceScale));
    final block = tester.getRect(find.byKey(ValueKey('pan${heavy.first}')));
    // Weights on the left in RTL.
    expect(block.center.dx, lessThan(scale.center.dx));
    // The level pan top, inside the 4 px padding: the weights sit lower.
    final h = scale.height - 8;
    final levelPanTop = scale.top + 4 + h * 0.16 + h * 0.5;
    expect(block.bottom, greaterThan(levelPanTop + 1));
  });
}
