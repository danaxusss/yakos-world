import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yakos_world/activities/noor/kind_choice.dart';
import 'package:yakos_world/activities/noor/kind_choice_screen.dart';
import 'package:yakos_world/app/app_services.dart';
import 'package:yakos_world/audio/voice.dart';
import 'package:yakos_world/data/app_database.dart';
import 'package:yakos_world/l10n/generated/app_localizations.dart';
import 'package:yakos_world/profiles/age_band.dart';

KindPack loadPack() => KindPack.fromJson(
  jsonDecode(File(KindPack.assetPath).readAsStringSync())
      as Map<String, dynamic>,
);

void main() {
  test('every story has pictures, Yako art and three languages', () {
    final pack = loadPack();
    expect(pack.reviewed, isFalse);
    for (final s in pack.scenarios) {
      expect(File(s.yakoAsset).existsSync(), isTrue, reason: s.id);
      for (final o in [s.kind, s.other]) {
        expect(kindPictures, contains(o.picture), reason: s.id);
      }
      for (final lang in ['en', 'ar', 'fr']) {
        expect(s.prompt[lang], isNotEmpty, reason: '${s.id} $lang');
        expect(s.kind.words[lang], isNotEmpty);
        expect(s.other.words[lang], isNotEmpty);
      }
    }
  });

  test('the other action asks to think again; the kind one solves', () {
    final pack = loadPack();
    final s = KindSession(scenarios: pack.scenarios, random: Random(1));
    expect(s.stories.length, 4);
    expect(s.choose(s.current.other), KindOutcome.thinkAgain);
    expect(s.isSolved, isFalse);
    expect(s.choose(s.current.kind), KindOutcome.kind);
    expect(s.choose(s.current.kind), KindOutcome.ignored);
    for (var i = 1; i < 4; i++) {
      s.next();
      s.choose(s.current.kind);
    }
    expect(s.isFinished, isTrue);
  });

  test('toddlers are shown the kind action', () {
    final s = KindSession(scenarios: loadPack().scenarios, errorless: true);
    expect(s.choose(s.current.other), KindOutcome.shown);
    expect(s.isSolved, isTrue);
  });

  testWidgets('choosing the kind action shows Yako doing it', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final profile = await db.addProfile(
      name: 'Y',
      ageBand: AgeBand.youngLearners.name,
    );
    final voice = RecordingVoice();
    final pack = loadPack();
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      AppServices(
        db: db,
        voice: voice,
        settings: AppSettings(db, profiles: [profile]),
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: KindChoiceScreen(pack: pack, random: Random(2)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final story = pack.scenarios.firstWhere(
      (s) => voice.said.single == s.promptText('en'),
    );

    await tester.tap(find.bySemanticsLabel(story.other.word('en')));
    await tester.pumpAndSettle();
    expect(voice.said.last, contains('how would they feel'));

    await tester.tap(find.bySemanticsLabel(story.kind.word('en')));
    await tester.pumpAndSettle();
    expect(voice.said.last, contains('That is kind'));
    expect(find.image(AssetImage(story.yakoAsset)), findsOneWidget);
  });
}
