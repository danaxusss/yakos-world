import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yakos_world/activities/scene_choice/scene_choice_pack.dart';
import 'package:yakos_world/activities/scene_choice/scene_choice_screen.dart';
import 'package:yakos_world/activities/sequence/sequence_screen.dart';
import 'package:yakos_world/activities/values/values_activities.dart';
import 'package:yakos_world/characters/cast.dart';
import 'package:yakos_world/l10n/generated/app_localizations.dart';
import 'package:yakos_world/profiles/age_band.dart';
import 'package:yakos_world/widgets/picture_art.dart';

import 'app_test.dart' show pumpApp;
import 'creative_islands_test.dart' show open;

SceneChoicePack scenePack(String name) => SceneChoicePack.fromJson(
  jsonDecode(File('assets/content/values/$name.json').readAsStringSync())
      as Map<String, dynamic>,
);

void main() {
  setUp(rootBundle.clear);

  testWidgets('a toddler names how Yako feels from his face', (tester) async {
    final (_, voice, _) = await pumpApp(
      tester,
      children: const [('Yaakoub', AgeBand.littleExplorers)],
    );
    await open(tester, 'Values House', 'How does Yako feel?');
    expect(find.byType(SceneChoiceScreen), findsOneWidget);
    expect(voice.said.last, 'Look at Yako. How does he feel?');

    final pack = scenePack('feelings');
    // The answer cards show faces too: only the big picture is the question.
    final onCards = find
        .descendant(
          of: find.byType(SceneChoiceCard),
          matching: find.byType(Image),
        )
        .evaluate()
        .toSet();
    final shown = find
        .descendant(
          of: find.byType(SceneChoiceScreen),
          matching: find.byType(Image),
        )
        .evaluate()
        .where((e) => !onCards.contains(e))
        .map((e) => (e.widget as Image).image)
        .whereType<AssetImage>()
        .map((a) => a.assetName)
        .toSet();
    final scene = pack.scenes.firstWhere((s) => shown.contains(s.yakoAsset));
    final answer = pack.choice(scene.answer).word('en');
    final options = find.descendant(
      of: find.byType(SceneChoiceScreen),
      matching: find.byType(SceneChoiceCard),
    );
    expect(options, findsNWidgets(2));
    for (final card in tester.widgetList<SceneChoiceCard>(options)) {
      expect(tester.getSize(find.byWidget(card)).width, greaterThan(72));
    }

    final other = tester
        .widgetList<SceneChoiceCard>(options)
        .firstWhere((c) => c.label != answer);
    await tester.tap(find.bySemanticsLabel(other.label));
    await tester.pumpAndSettle();
    expect(voice.said.last, other.label, reason: 'toddlers hear it named');
    expect(voice.said.last, isNot(contains('look again')));

    await tester.tap(find.bySemanticsLabel(answer));
    await tester.pumpAndSettle();
    expect(voice.said.last, '$answer! Yes! You know how Yako feels.');
    expect(find.bySemanticsLabel('Next'), findsOneWidget);
  });

  testWidgets('a story about Yako is not told when Fati plays', (tester) async {
    final (_, voice, settings) = await pumpApp(tester);
    await settings.chooseHero(GameCharacter.fati);
    await tester.pumpAndSettle();
    await open(tester, 'Values House', 'How does Fati feel?');
    expect(voice.said.last, 'Look at Fati. How does she feel?');
    expect(find.text('Look at Fati. How does she feel?'), findsOneWidget);
    expect(find.textContaining('Yako'), findsNothing);
  });

  testWidgets('magic words: listen to a scene and pick the polite word', (
    tester,
  ) async {
    final (_, voice, _) = await pumpApp(tester);
    await open(tester, 'Values House', 'Magic words');
    expect(find.byType(SceneChoiceScreen), findsOneWidget);
    final pack = scenePack('manners');
    final scene = pack.scenes.firstWhere(
      (s) => s.promptText('en') == voice.said.last,
    );
    final answer = pack.choice(scene.answer).word('en');
    final cards = tester.widgetList<SceneChoiceCard>(
      find.byType(SceneChoiceCard),
    );
    expect(cards, hasLength(3));
    final other = cards.firstWhere((c) => c.label != answer);

    await tester.tap(find.bySemanticsLabel(other.label));
    await tester.pumpAndSettle();
    expect(voice.said.last, "${other.label}? Hmm, let's look again.");

    await tester.tap(find.bySemanticsLabel(answer));
    await tester.pumpAndSettle();
    expect(voice.said.last, '$answer! Yes! What lovely manners!');
  });

  testWidgets('helping hands puts a helping routine in order', (tester) async {
    final (_, voice, _) = await pumpApp(tester);
    await open(tester, 'Values House', 'Helping hands');
    expect(find.byType(HelpingHandsScreen), findsOneWidget);
    expect(find.byType(SequenceScreen), findsOneWidget);
    final en = lookupAppLocalizations(const Locale('en'));
    expect(
      helpingRoutines.map((r) => r.instruction(en)),
      contains(voice.said.last),
    );
    // The routine's own picture shows beside Yako.
    final scene = tester.widget<PictureArt>(
      find.descendant(
        of: find.byKey(const ValueKey('sequenceScene')),
        matching: find.byType(PictureArt),
      ),
    );
    expect(helpingRoutines.map((r) => r.scene), contains(scene.asset));
    for (final r in helpingRoutines) {
      expect(File(r.scene).existsSync(), isTrue, reason: r.scene);
    }
  });

  testWidgets('Values House opens in Arabic, right to left', (tester) async {
    final (_, voice, _) = await pumpApp(tester, language: 'ar');
    await open(tester, 'بيت القيم', 'بِماذا يَشْعُرُ ياكو؟');
    expect(find.byType(SceneChoiceScreen), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.byType(SceneChoiceScreen))),
      TextDirection.rtl,
    );
    expect(voice.said.last, isNotEmpty);
  });
}
