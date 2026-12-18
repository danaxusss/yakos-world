import 'dart:math';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yakos_world/activities/scratch/scratch_reveal.dart';
import 'package:yakos_world/activities/scratch/scratch_screen.dart';
import 'package:yakos_world/app/app_services.dart';
import 'package:yakos_world/audio/voice.dart';
import 'package:yakos_world/data/app_database.dart';
import 'package:yakos_world/l10n/generated/app_localizations.dart';
import 'package:yakos_world/profiles/age_band.dart';
import 'package:yakos_world/widgets/friend_game_bar.dart';

void main() {
  test('rubbing most tiles reveals the picture', () {
    final s = ScratchSession(
      band: AgeBand.littleExplorers,
      pictures: ['cat', 'dog'],
      totalRounds: 2,
      random: Random(1),
    );
    expect(s.tileCount, 12);
    final needed = (12 * scratchRevealShare).ceil();
    for (var i = 0; i < needed - 1; i++) {
      expect(s.rub(i), ScratchOutcome.cleared);
    }
    expect(s.rub(0), ScratchOutcome.ignored, reason: 'already gone');
    expect(s.rub(needed - 1), ScratchOutcome.revealed);
    expect(s.isRevealed, isTrue);
    expect(s.coveredCount, 0);
    expect(s.rub(11), ScratchOutcome.ignored);
    final first = s.picture;
    s.next();
    expect(s.picture, isNot(first));
    expect(s.coveredCount, 12);
  });

  test('pictures do not repeat back to back across reshuffles', () {
    final s = ScratchSession(
      band: AgeBand.brightStars,
      pictures: ['a', 'b', 'c'],
      totalRounds: 30,
      random: Random(3),
    );
    String? last;
    while (true) {
      expect(s.picture, isNot(last));
      last = s.picture;
      for (var i = 0; i < s.tileCount && !s.isRevealed; i++) {
        s.rub(i);
      }
      if (s.isFinished) break;
      s.next();
    }
    expect(s.finishedRounds, 30);
  });

  test('tileAt maps board fractions to tiles', () {
    final s = ScratchSession(band: AgeBand.curiousMinds, pictures: ['a']);
    expect(s.tileAt(0, 0), 0);
    expect(s.tileAt(0.99, 0), s.columns - 1);
    expect(s.tileAt(0, 0.99), (s.rows - 1) * s.columns);
    expect(s.tileAt(1.2, 0.5), isNull);
  });

  testWidgets('dragging across the board reveals and names the animal', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final profile = await db.addProfile(
      name: 'Y',
      ageBand: AgeBand.littleExplorers.name,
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
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ScratchScreen(random: Random(2), rounds: 1),
        ),
      ),
    );
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
    expect(voice.said.last, contains('hidden animal'));

    final board = tester.getRect(find.bySemanticsLabel(RegExp('hidden')));
    // Sweep each row of tiles from side to side.
    for (var r = 0; r < 3; r++) {
      final y = board.top + board.height * (r + 0.5) / 3;
      final g = await tester.startGesture(Offset(board.left + 5, y));
      for (var x = board.left + 5; x < board.right - 5; x += 20) {
        await g.moveTo(Offset(x, y));
      }
      await g.up();
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(voice.said.last, isNot(contains('hidden animal')));
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.byType(PlayAgainButton), findsOneWidget);
  });
}
