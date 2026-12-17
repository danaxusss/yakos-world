import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yakos_world/activities/noor/noor_activities.dart';
import 'package:yakos_world/activities/sequence/sequence_pack.dart';
import 'package:yakos_world/activities/sequence/sequence_screen.dart';
import 'package:yakos_world/activities/sequence/sequence_session.dart';
import 'package:yakos_world/app/app_services.dart';
import 'package:yakos_world/audio/voice.dart';
import 'package:yakos_world/data/app_database.dart';
import 'package:yakos_world/l10n/generated/app_localizations.dart';
import 'package:yakos_world/profiles/age_band.dart';

SequencePack load(String name) => SequencePack.fromJson(
  jsonDecode(File('assets/content/noor/$name.json').readAsStringSync())
      as Map<String, dynamic>,
);

void main() {
  for (final (name, pictures) in [
    ('wudu', wuduPictures),
    ('salah', salahPictures),
  ]) {
    test('$name pack is complete and pending review', () {
      final pack = load(name);
      expect(pack.reviewed, isFalse);
      for (final step in pack.steps) {
        expect(pictures, contains(step.picture), reason: step.id);
        for (final lang in ['en', 'ar', 'fr']) {
          expect(step.words[lang], isNotEmpty, reason: '${step.id} $lang');
        }
      }
    });
  }

  test('wudu starts with bismillah and ends with the feet', () {
    final steps = load('wudu').steps.map((s) => s.id);
    expect(steps.first, 'bismillah');
    expect(steps.last, 'feet');
  });

  test('tapping in order fills every place', () {
    final pack = load('wudu');
    final s = SequenceSession(pack: pack, random: Random(1));
    for (var i = 0; i < pack.steps.length - 1; i++) {
      expect(s.tap(i), PlaceOutcome.placed);
    }
    expect(s.tap(pack.steps.length - 1), PlaceOutcome.finished);
    expect(s.isFinished, isTrue);
    expect(s.pool, isEmpty);
  });

  test('a card that is not next wobbles; toddlers see the right card', () {
    final pack = load('wudu');
    final s = SequenceSession(pack: pack, random: Random(2));
    expect(s.tap(3), PlaceOutcome.tryAgain);
    expect(s.placedCount, 0);
    expect(s.hint, 0);
    final t = SequenceSession(pack: pack, errorless: true);
    expect(t.tap(3), PlaceOutcome.shown);
  });

  test('cards with the same picture can fill either place', () {
    final pack = load('salah');
    final s = SequenceSession(pack: pack, random: Random(3));
    expect(s.tap(0), PlaceOutcome.placed);
    // Stand up again (itidal) looks like standing: it may go second.
    expect(s.tap(3), PlaceOutcome.placed);
    expect(s.tap(2), PlaceOutcome.placed);
    expect(s.tap(1), PlaceOutcome.placed);
  });

  test('younger children only place the last steps', () {
    expect(prefilledFor(AgeBand.littleExplorers, 9), 6);
    expect(prefilledFor(AgeBand.curiousMinds, 9), 4);
    expect(prefilledFor(AgeBand.brightStars, 9), 0);
    final s = SequenceSession(pack: load('wudu'), prefilled: 6);
    expect(s.pool.length, 3);
    expect(s.tap(0), PlaceOutcome.ignored);
  });

  testWidgets('the wudu screen speaks, hints and celebrates', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final profile = await db.addProfile(
      name: 'Y',
      ageBand: AgeBand.littleExplorers.name,
    );
    final settings = AppSettings(db, profiles: [profile]);
    final voice = RecordingVoice();
    final pack = load('wudu');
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
          home: SequenceScreen(
            assetPath: '',
            instructionKey: 'noorWuduInstruction',
            instruction: (l10n) => l10n.noorWuduInstruction,
            pictures: wuduPictures,
            pack: pack,
            random: Random(4),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(voice.said.single, contains('wudu'));
    expect(find.byType(StepCard), findsNWidgets(3));

    // Toddler taps the last step first: it is named, never "wrong".
    await tester.tap(find.bySemanticsLabel('Wash your feet'));
    await tester.pumpAndSettle();
    expect(voice.said.last, 'Wash your feet');

    for (final word in ['Wipe your head', 'Wipe your ears', 'Wash your feet']) {
      await tester.tap(find.bySemanticsLabel(word));
      await tester.pumpAndSettle();
    }
    expect(voice.said.last, contains('Hooray'));
    expect(find.byIcon(Icons.replay_rounded), findsOneWidget);
  });
}
