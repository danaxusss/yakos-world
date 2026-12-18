import 'dart:math';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yakos_world/activities/tictactoe/tictactoe.dart';
import 'package:yakos_world/activities/tictactoe/tictactoe_screen.dart';
import 'package:yakos_world/app/app_services.dart';
import 'package:yakos_world/audio/voice.dart';
import 'package:yakos_world/data/app_database.dart';
import 'package:yakos_world/l10n/generated/app_localizations.dart';
import 'package:yakos_world/profiles/age_band.dart';
import 'package:yakos_world/widgets/friend_game_bar.dart';

/// Builds a board from a 9-character picture: `x` child, `o` Yako, `.` empty.
List<Mark?> boardOf(String s) => [
  for (final c in s.split(''))
    switch (c) {
      'x' => Mark.child,
      'o' => Mark.yako,
      _ => null,
    },
];

/// A Random that always takes the thought-out move.
class SmartRandom implements Random {
  @override
  double nextDouble() => 0;
  @override
  int nextInt(int max) => 0;
  @override
  bool nextBool() => false;
}

void main() {
  setUp(rootBundle.clear);

  test('every line of three wins; a full board with none is a draw', () {
    for (final line in ticTacToeLines) {
      final board = List<Mark?>.filled(9, null);
      for (final i in line) {
        board[i] = Mark.child;
      }
      expect(winningLine(board, Mark.child), line);
      expect(winningLine(board, Mark.yako), isNull);
    }
    expect(ticTacToeLines, hasLength(8));
    expect(winningLine(boardOf('xoxxoooxx'), Mark.child), isNull);
    expect(winningLine(boardOf('xoxxoooxx'), Mark.yako), isNull);

    // The child plays a game that ends in a draw against a smart Yako.
    final s = TicTacToeSession(
      band: AgeBand.brightStars,
      totalRounds: 1,
      random: SmartRandom(),
    );
    expect(s.play(4), MoveOutcome.placed);
    expect(s.yakoPlay().cell, 0); // Centre taken: a corner.
    expect(s.play(8), MoveOutcome.placed);
    expect(s.yakoPlay().cell, 2);
    expect(s.play(1), MoveOutcome.placed); // Blocks 0-1-2.
    expect(s.yakoPlay().cell, 7); // Blocks 1-4-7.
    expect(s.play(3), MoveOutcome.placed);
    expect(s.yakoPlay().cell, 5); // Blocks 3-4-5.
    expect(s.play(6), MoveOutcome.draw);
    expect(s.isRoundOver, isTrue);
    expect(s.line, isNull);
    expect(s.isFinished, isTrue);
    expect(s.childWins, 0);
  });

  test('at brightStars Yako wins when it can, else blocks', () {
    final random = SmartRandom();
    // Yako can win on 5 (3-4-5) and the child threatens 2: winning first.
    expect(
      chooseYakoMove(boardOf('xx.oo...x'), AgeBand.brightStars, random),
      5,
    );
    // Only the child threatens (0-1-2): block.
    expect(
      chooseYakoMove(boardOf('xx..o....'), AgeBand.brightStars, random),
      2,
    );
    // Nothing to win or block: the centre, then a corner.
    expect(
      chooseYakoMove(boardOf('x........'), AgeBand.brightStars, random),
      4,
    );
    expect(
      chooseYakoMove(boardOf('....x....'), AgeBand.brightStars, random),
      0,
    );

    // With a seeded Random, Yako blocks most of the time but not always.
    final seeded = Random(42);
    var blocks = 0;
    for (var i = 0; i < 200; i++) {
      final move = chooseYakoMove(
        boardOf('xx..o....'),
        AgeBand.brightStars,
        seeded,
      );
      if (move == 2) blocks++;
    }
    expect(blocks, greaterThan(140));
    expect(blocks, lessThan(200));
  });

  test('youngLearners Yako blocks only sometimes', () {
    final seeded = Random(7);
    var blocks = 0;
    for (var i = 0; i < 300; i++) {
      final move = chooseYakoMove(
        boardOf('xx..o....'),
        AgeBand.youngLearners,
        seeded,
      );
      if (move == 2) blocks++;
    }
    // ~30% smart plus random hits of 1 in 6.
    expect(blocks, inInclusiveRange(60, 160));
  });

  test('Yako never plays an occupied square; taken squares are ignored', () {
    final random = Random(3);
    for (final band in AgeBand.values) {
      for (var game = 0; game < 50; game++) {
        final s = TicTacToeSession(band: band, random: random);
        while (!s.isFinished) {
          final free = emptyCells(s.board);
          final taken = [
            for (var i = 0; i < 9; i++)
              if (s.board[i] != null) i,
          ];
          for (final t in taken) {
            expect(s.play(t), MoveOutcome.ignored);
          }
          final outcome = s.play(free[random.nextInt(free.length)]);
          expect(outcome, isNot(MoveOutcome.ignored));
          if (!s.isRoundOver) {
            final before = s.board;
            final (:cell, outcome: yako) = s.yakoPlay();
            expect(before[cell], isNull);
            expect(s.board[cell], Mark.yako);
            expect(yako, isNot(MoveOutcome.ignored));
          }
          if (s.isRoundOver) {
            expect(s.play(free.first), MoveOutcome.ignored);
            s.next();
          } else {
            // The child cannot play twice, Yako only on its turn.
            expect(s.isYakoTurn, isFalse);
            expect(s.yakoPlay().outcome, MoveOutcome.ignored);
          }
        }
        expect(s.finishedRounds, 3);
      }
    }
  });

  test('a child win is counted and highlights the line', () {
    final s = TicTacToeSession(
      band: AgeBand.brightStars,
      totalRounds: 2,
      random: SmartRandom(),
    );
    s.play(0);
    expect(s.yakoPlay().cell, 4);
    s.play(8);
    expect(s.yakoPlay().cell, 2); // Now Yako threatens 6.
    expect(s.play(6), MoveOutcome.placed); // Blocks, and makes a fork.
    expect(s.yakoPlay().cell, 7); // Blocks 6-7-8 ...
    expect(s.play(3), MoveOutcome.childWon); // ... but 0-3-6 is open.
    expect(s.line, [0, 3, 6]);
    expect(s.childWins, 1);
    expect(s.finishedRounds, 1);
    expect(s.isFinished, isFalse);
    s.next();
    expect(s.board.every((c) => c == null), isTrue);
    expect(s.turn, Mark.child);
    expect(s.line, isNull);
  });

  for (final locale in [const Locale('en'), const Locale('ar')]) {
    testWidgets('${locale.languageCode}: playing a full board finishes', (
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
            locale: locale,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: TicTacToeScreen(random: Random(3), rounds: 1),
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
      expect(voice.said.last, l10n.tictactoeInstruction);

      // Square 0 sits on the start side: left in LTR, right in RTL.
      final first = tester.getCenter(find.byKey(const ValueKey('cell0')));
      final last = tester.getCenter(find.byKey(const ValueKey('cell2')));
      if (locale.languageCode == 'ar') {
        expect(first.dx, greaterThan(last.dx));
      } else {
        expect(first.dx, lessThan(last.dx));
      }
      final size = tester.getSize(find.byKey(const ValueKey('cell4')));
      expect(size.width, greaterThanOrEqualTo(72));

      // Tap every square in turn; taken ones are ignored.
      final ends = {l10n.tictactoeYouWin, l10n.tictactoeGoodGame};
      for (var i = 0; i < 9 && !ends.contains(voice.said.last); i++) {
        await tester.tap(find.byKey(ValueKey('cell$i')));
        await tester.pump();
        await tester.pump(yakoThinkTime);
        await tester.pump(const Duration(milliseconds: 300));
      }
      expect(
        voice.said.last,
        anyOf(l10n.tictactoeYouWin, l10n.tictactoeGoodGame),
      );
      await tester.pump(boardEndPause);
      await tester.pumpAndSettle();
      expect(find.byType(PlayAgainButton), findsOneWidget);
      expect(voice.said.last, l10n.celebration);
    });
  }
}
