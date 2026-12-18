import 'dart:math';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yakos_world/activities/positions/positions.dart';
import 'package:yakos_world/activities/positions/positions_screen.dart';
import 'package:yakos_world/activities/tap_choice/tap_choice_session.dart';
import 'package:yakos_world/app/app_services.dart';
import 'package:yakos_world/audio/voice.dart';
import 'package:yakos_world/data/app_database.dart';
import 'package:yakos_world/l10n/generated/app_localizations.dart';
import 'package:yakos_world/profiles/age_band.dart';
import 'package:yakos_world/widgets/friend_game_bar.dart';

void main() {
  setUp(rootBundle.clear);

  test('rounds offer distinct places the band knows, one of them asked', () {
    for (final band in AgeBand.values) {
      final s = PlacesSession(
        band: band,
        animals: ['cat', 'dog'],
        totalRounds: 50,
        random: Random(band.index),
      );
      Place? last;
      while (!s.isFinished) {
        final r = s.current;
        expect(r.choices.toSet().length, r.choices.length);
        expect(r.choices.every(placesFor(band).contains), isTrue);
        expect(r.choices.length, placeChoicesFor(band));
        expect(r.target, isNot(last), reason: 'no repeat');
        last = r.target;
        expect(s.tap(r.answer), TapOutcome.correct);
        s.next();
      }
    }
  });

  test('toddlers explore; older children get a gentle retry', () {
    final t = PlacesSession(band: AgeBand.littleExplorers, animals: ['cat']);
    expect(t.tap(1 - t.current.answer), TapOutcome.explored);
    final o = PlacesSession(band: AgeBand.brightStars, animals: ['cat']);
    expect(o.tap((o.current.answer + 1) % 4), TapOutcome.tryAgain);
    expect(o.tap(o.current.answer), TapOutcome.correct);
    expect(o.firstTry, isFalse);
  });

  for (final lang in ['en', 'ar']) {
    testWidgets('$lang: tapping the asked place finishes the game', (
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
            home: PlacesScreen(random: Random(4), rounds: 1),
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
      expect(find.byType(PlacesScreen), findsOneWidget);
      final l10n = lookupAppLocalizations(Locale(lang));
      final asked = Place.values.firstWhere(
        (p) => placeQuestion(l10n, p).$2 == voice.said.last,
      );
      // Four scenes for ages 6-8.
      for (final p in Place.values) {
        expect(find.byKey(ValueKey('scene${p.name}')), findsOneWidget);
      }
      await tester.tap(find.byKey(ValueKey('scene${asked.name}')));
      await tester.pump();
      expect(voice.said.last, placeName(l10n, asked).$2);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(find.byType(PlayAgainButton), findsOneWidget);
    });
  }
}
