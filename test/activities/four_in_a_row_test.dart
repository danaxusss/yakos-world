import 'dart:math';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yakos_world/activities/four_in_a_row/four_in_a_row.dart';
import 'package:yakos_world/activities/four_in_a_row/four_in_a_row_screen.dart';
import 'package:yakos_world/app/app_services.dart';
import 'package:yakos_world/audio/voice.dart';
import 'package:yakos_world/data/app_database.dart';
import 'package:yakos_world/l10n/generated/app_localizations.dart';
import 'package:yakos_world/profiles/age_band.dart';
import 'package:yakos_world/widgets/friend_game_bar.dart';

/// Builds a board from 5 rows of 6 characters (top row first): `x` child,
/// `o` Yako, `.` empty.
FourBoard boardOf(List<String> rows) => [
  for (final row in rows)
    for (final c in row.split(''))
      switch (c) {
        'x' => Mark.child,
        'o' => Mark.yako,
        _ => null,
      },
];

/// A Random that always takes the thought-out move and the first choice.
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

  test('discs fall to the lowest free hole; full columns are closed', () {
    final board = boardOf(['x.....', 'o.....', 'x.....', 'o.....', 'x....o']);
    expect(landingRow(board, 0), isNull);
    expect(landingRow(board, 1), 4);
    expect(landingRow(board, 5), 3);
    expect(openColumns(board), [1, 2, 3, 4, 5]);
  });

  test('four in a row across, down and on both slants', () {
    final across = boardOf(['......', '......', '......', '......', '.xxxx.']);
    expect(fourLine(across, Mark.child), [25, 26, 27, 28]);
    expect(fourLine(across, Mark.yako), isNull);
    final down = boardOf(['......', '.....o', '.....o', '.....o', '.....o']);
    expect(fourLine(down, Mark.yako), hasLength(4));
    final slant = boardOf(['......', '...x..', '..xo..', '.xoo..', 'xooo..']);
    expect(fourLine(slant, Mark.child), hasLength(4));
    final back = boardOf(['......', 'o.....', 'xo....', 'xxo...', 'xxxo..']);
    expect(fourLine(back, Mark.yako), hasLength(4));
    final three = boardOf(['......', '......', '......', '......', 'xxx.xx']);
    expect(fourLine(three, Mark.child), isNull);
  });

  test('a thoughtful Yako wins first, then blocks', () {
    final random = SmartRandom();
    // Yako can win in column 3; the child could win in column 5.
    final both = boardOf(['......', '......', '...o.x', '...o.x', '...o.x']);
    expect(chooseFourMove(both, AgeBand.brightStars, random), 3);
    // Only the child threatens: block column 3.
    final block = boardOf(['......', '......', '......', '......', 'xxx.oo']);
    expect(chooseFourMove(block, AgeBand.brightStars, random), 3);
    expect(chooseFourMove(block, AgeBand.youngLearners, random), 3);
    // The youngest bands only ever play at random.
    expect(fourSmartChanceFor(AgeBand.littleExplorers), 0);
    expect(fourSmartChanceFor(AgeBand.curiousMinds), 0);
    expect(
      fourSmartChanceFor(AgeBand.youngLearners),
      lessThan(fourSmartChanceFor(AgeBand.brightStars)),
    );

    // Seeded: older Yako blocks more often than younger Yako, never always.
    int blocks(AgeBand band) {
      final seeded = Random(11);
      var n = 0;
      for (var i = 0; i < 300; i++) {
        if (chooseFourMove(block, band, seeded) == 3) n++;
      }
      return n;
    }

    expect(blocks(AgeBand.brightStars), lessThan(300));
    expect(
      blocks(AgeBand.brightStars),
      greaterThan(blocks(AgeBand.youngLearners)),
    );
  });

  test('random games never break the rules and always end', () {
    final random = Random(5);
    for (final band in AgeBand.values) {
      for (var game = 0; game < 30; game++) {
        final s = FourInARowSession(band: band, random: random);
        while (!s.isFinished) {
          final open = openColumns(s.board);
          for (var c = 0; c < fourColumns; c++) {
            if (!open.contains(c)) expect(s.play(c), MoveOutcome.ignored);
          }
          expect(s.play(-1), MoveOutcome.ignored);
          final outcome = s.play(open[random.nextInt(open.length)]);
          expect(outcome, isNot(MoveOutcome.ignored));
          if (!s.isRoundOver) {
            // The child cannot play twice.
            expect(s.play(open.first), MoveOutcome.ignored);
            final before = s.board;
            final (:column, outcome: yako) = s.yakoPlay();
            expect(openColumns(before), contains(column));
            expect(s.board[s.lastCell!], Mark.yako);
            expect(yako, isNot(MoveOutcome.ignored));
          }
          if (s.isRoundOver) {
            if (s.result != MoveOutcome.draw) expect(s.line, hasLength(4));
            s.next();
          }
        }
        expect(s.finishedRounds, 2);
      }
    }
  });

  test('a child win is counted and the next board starts empty', () {
    final s = FourInARowSession(
      band: AgeBand.youngLearners,
      random: SmartRandom(),
    );
    // SmartRandom: Yako blocks when it can, else plays column 0.
    expect(s.play(2), MoveOutcome.placed);
    expect(s.yakoPlay().column, 0);
    expect(s.play(3), MoveOutcome.placed);
    expect(s.yakoPlay().column, 0);
    expect(s.play(4), MoveOutcome.placed);
    // Both ends are open: Yako blocks one, the child takes the other.
    expect(s.yakoPlay().column, 1);
    expect(s.play(5), MoveOutcome.childWon);
    expect(s.line, hasLength(4));
    expect(s.childWins, 1);
    expect(s.isFinished, isFalse);
    s.next();
    expect(s.board.every((c) => c == null), isTrue);
    expect(s.turn, Mark.child);
    expect(s.lastCell, isNull);
  });

  for (final locale in [const Locale('en'), const Locale('ar')]) {
    testWidgets('${locale.languageCode}: a full game ends kindly', (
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
            locale: locale,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: FourInARowScreen(random: Random(3), rounds: 1),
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
      final l10n = lookupAppLocalizations(locale);
      expect(voice.said.last, l10n.fourInARowInstruction);

      // Column 0 sits on the start side: left in LTR, right in RTL.
      final first = tester.getCenter(find.byKey(const ValueKey('column0')));
      final last = tester.getCenter(find.byKey(const ValueKey('column5')));
      if (locale.languageCode == 'ar') {
        expect(first.dx, greaterThan(last.dx));
      } else {
        expect(first.dx, lessThan(last.dx));
      }
      expect(
        tester.getSize(find.byKey(const ValueKey('column0'))).width,
        greaterThanOrEqualTo(72),
      );

      // Drop discs column after column until the board ends.
      final ends = {l10n.fourInARowYouWin, l10n.fourInARowGoodGame};
      for (var i = 0; i < 60 && !ends.contains(voice.said.last); i++) {
        await tester.tap(find.byKey(ValueKey('column${i % fourColumns}')));
        await tester.pump();
        await tester.pump(fourThinkTime);
        await tester.pump(fourDropTime);
      }
      expect(voice.said.last, anyOf(ends.toList()));
      await tester.pump(fourEndPause);
      await tester.pumpAndSettle();
      expect(find.byType(PlayAgainButton), findsOneWidget);
      expect(voice.said.last, l10n.celebration);
    });
  }
}
