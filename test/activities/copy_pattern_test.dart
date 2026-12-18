import 'dart:math';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yakos_world/activities/copy_pattern/copy_pattern.dart';
import 'package:yakos_world/activities/copy_pattern/copy_pattern_screen.dart';
import 'package:yakos_world/app/app_services.dart';
import 'package:yakos_world/audio/voice.dart';
import 'package:yakos_world/data/app_database.dart';
import 'package:yakos_world/l10n/generated/app_localizations.dart';
import 'package:yakos_world/profiles/age_band.dart';
import 'package:yakos_world/widgets/friend_game_bar.dart';

/// Paints every cell of the round with the model's colours.
void solve(CopyPatternSession s) {
  for (var i = 0; i < s.cellCount; i++) {
    s.select(s.model[i]);
    s.paint(i);
  }
}

void main() {
  // A cached asset future from an earlier test never completes in the next
  // test's fake clock.
  setUp(rootBundle.clear);

  test('patterns use at least two colours and grow with age', () {
    for (final mode in PatternMode.values) {
      var last = 0;
      for (final band in AgeBand.values) {
        final s = CopyPatternSession(mode: mode, band: band, random: Random(1));
        expect(s.model.toSet().length, greaterThanOrEqualTo(2));
        expect(s.model.every(s.palette.contains), isTrue);
        expect(s.cellCount, greaterThanOrEqualTo(last));
        last = s.cellCount;
      }
    }
  });

  test('a right copy solves the round; wrong cells are emptied', () {
    final s = CopyPatternSession(
      mode: PatternMode.mosaic,
      band: AgeBand.youngLearners,
      totalRounds: 2,
      random: Random(5),
    );
    // Paint everything with a colour that is wrong for cell 0.
    final wrongColor = s.palette.firstWhere((c) => c != s.model[0]);
    for (var i = 0; i < s.cellCount - 1; i++) {
      s.select(i == 0 ? wrongColor : s.model[i]);
      expect(s.paint(i), PaintOutcome.painted);
    }
    s.select(s.model.last);
    expect(s.paint(s.cellCount - 1), PaintOutcome.tryAgain);
    expect(s.wrongCells, {0});
    expect(s.copy[0], isNull);
    expect(s.copy[1], s.model[1]);
    s.select(s.model[0]);
    expect(s.paint(0), PaintOutcome.solved);
    expect(s.firstTry, isFalse);
    final model = s.model;
    s.next();
    expect(s.model, isNot(model));
    expect(s.copy.every((c) => c == null), isTrue);
    solve(s);
    expect(s.isFinished, isTrue);
  });

  for (final mode in PatternMode.values) {
    testWidgets('${mode.name}: painting the copy finishes the game', (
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
            home: CopyPatternScreen(mode: mode, random: Random(3), rounds: 1),
          ),
        ),
      );
      // Let the colour pack load from the asset bundle.
      for (var i = 0; i < 20 && voice.said.isEmpty; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await tester.pump();
      }
      if (mode == PatternMode.train) {
        expect(voice.said.last, contains('Look at the train'));
        await tester.pump(trainLookTime);
        await tester.pumpAndSettle();
        expect(voice.said.last, contains('same train'));
        expect(find.byIcon(Icons.visibility_rounded), findsOneWidget);
      } else {
        await tester.pumpAndSettle();
        expect(voice.said.last, contains('same picture'));
      }
      // Same seed, same pattern as the screen's session.
      final twin = CopyPatternSession(
        mode: mode,
        band: AgeBand.curiousMinds,
        random: Random(3),
      );
      for (var i = 0; i < twin.cellCount; i++) {
        await tester.tap(find.bySemanticsLabel(twin.model[i]));
        await tester.pump();
        expect(voice.said.last, twin.model[i]);
        await tester.tap(find.byKey(ValueKey('cell$i')));
        await tester.pump();
      }
      expect(voice.said.last, 'Great job!');
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(find.byType(PlayAgainButton), findsOneWidget);
    });
  }
}
