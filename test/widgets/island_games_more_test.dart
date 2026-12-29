import 'package:flame/game.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yakos_world/activities/feed_camel/feed_camel_screen.dart';
import 'package:yakos_world/activities/letter_balloons/letter_balloons_game.dart';
import 'package:yakos_world/activities/letter_balloons/letter_balloons_screen.dart';
import 'package:yakos_world/activities/number_choice/number_choice_screen.dart';
import 'package:yakos_world/activities/number_choice/number_train.dart';
import 'package:yakos_world/activities/picture_pick/picture_pick_screen.dart';
import 'package:yakos_world/profiles/age_band.dart';
import 'package:yakos_world/widgets/picture_art.dart';

import 'app_test.dart' show pumpApp;
import 'creative_islands_test.dart' show open;

/// Picture assets shown outside the choice cards (the prompt).
Set<String?> promptAssets(WidgetTester tester) => {
  for (final art in tester.widgetList<PictureArt>(
    find.byWidgetPredicate(
      (w) =>
          w is PictureArt &&
          find
              .ancestor(of: find.byWidget(w), matching: find.byType(PickCard))
              .evaluate()
              .isEmpty,
    ),
  ))
    art.asset,
};

Future<void> tapCard(WidgetTester tester, String asset) async {
  final card = find.byWidgetPredicate(
    (w) => w is PickCard && w.picture.asset == asset,
  );
  expect(tester.getSize(card).width, greaterThanOrEqualTo(72));
  await tester.tap(card);
  await tester.pump();
  expect(tester.widget<PickCard>(card).popped, isTrue);
}

void main() {
  setUp(rootBundle.clear);

  testWidgets('letter balloons (Arabic, toddler): balloons rise and pop', (
    tester,
  ) async {
    final (_, voice, _) = await pumpApp(
      tester,
      language: 'ar',
      children: const [('Yaakoub', AgeBand.littleExplorers)],
    );
    await open(tester, 'حديقة الحروف', 'بالوناتُ الحُروف', settle: false);
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(LetterBalloonsScreen), findsOneWidget);
    expect(voice.said.last, startsWith('فَرْقِعِ البالوناتِ الَّتي تَقولُ: '));

    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    final game = tester
        .widget<GameWidget<LetterBalloonsGame>>(
          find.byType(GameWidget<LetterBalloonsGame>),
        )
        .game!;
    final balloons = game.children.whereType<RisingBalloon>().toList();
    expect(balloons, isNotEmpty);
    expect(game.targetsVisible, greaterThan(0));

    final balloon = balloons.firstWhere(
      (b) => b.position.y > 0 && b.position.y < game.size.y,
    );
    // Through the render box, because the whole interface may be scaled.
    final box = tester.renderObject<RenderBox>(
      find.byType(GameWidget<LetterBalloonsGame>),
    );
    final before = voice.said.length;
    await tester.tapAt(
      box.localToGlobal(Offset(balloon.position.x, balloon.position.y)),
    );
    await tester.pump(const Duration(milliseconds: 50));
    // Toddlers: every balloon pops and is named.
    expect(voice.said.length, before + 1);
    expect(balloon.popping, isTrue);
    await tester.pump(const Duration(seconds: 3));
    await tester.tap(find.byIcon(Icons.home_rounded));
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('first sound: pick the picture that starts with the letter', (
    tester,
  ) async {
    final (_, voice, _) = await pumpApp(tester);
    await open(tester, 'Alphabet Meadow', 'First sound', settle: false);
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(PicturePickScreen), findsOneWidget);
    expect(voice.said.last, startsWith('What starts with '));

    final cards = tester.widgetList<PickCard>(find.byType(PickCard)).toList();
    expect(cards, hasLength(3));
    // The shown letter is the first letter of exactly one English word.
    final letter = tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data)
        .firstWhere((d) => d != null && d.length == 1 && d != '?')!;
    final right = cards.firstWhere((c) => c.label.startsWith(letter));
    await tapCard(tester, right.picture.asset);
    expect(voice.said.last, '${right.label}! Great job!');
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('feed Jamal (toddler): he eats when the bowl is right', (
    tester,
  ) async {
    final (_, voice, _) = await pumpApp(
      tester,
      children: const [('Yaakoub', AgeBand.littleExplorers)],
    );
    await open(tester, 'Number Beach', 'Feed Jamal', settle: false);
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(FeedCamelScreen), findsOneWidget);
    final asked = RegExp(r'^Jamal wants dates! Give him (\d+)\.$')
        .firstMatch(voice.said.last)!;
    final n = int.parse(asked.group(1)!);
    final dates = find.bySemanticsLabel('Feed Jamal');
    expect(tester.getSize(dates.first).width, greaterThanOrEqualTo(72));
    for (var i = 1; i < n; i++) {
      await tester.tap(dates.first);
      await tester.pump(const Duration(milliseconds: 100));
      expect(voice.said.last, '$i');
    }
    await tester.tap(dates.first);
    await tester.pump(const Duration(milliseconds: 100));
    expect(voice.said.last, '$n! Yum! Thank you!');
    await tester.pump(const Duration(seconds: 3));
    expect(voice.said.last, startsWith('Jamal wants dates!'));
  });

  testWidgets('number train (French) asks for the missing number', (
    tester,
  ) async {
    final (_, voice, _) = await pumpApp(
      tester,
      language: 'fr',
      children: const [('Yaakoub', AgeBand.brightStars)],
    );
    await open(
      tester,
      'La plage des nombres',
      'Le train des nombres',
      settle: false,
    );
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(NumberChoiceScreen), findsOneWidget);
    expect(voice.said.last, 'Quel nombre manque ?');
    expect(find.byType(NumberTrain), findsOneWidget);
    expect(find.text('?'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('find the shadow (French): tap the matching shadow', (
    tester,
  ) async {
    final (_, voice, _) = await pumpApp(tester, language: 'fr');
    await open(
      tester,
      'La forêt de la logique',
      "Trouve l'ombre",
      settle: false,
    );
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(PicturePickScreen), findsOneWidget);
    expect(voice.said.last, "Trouve l'ombre");
    final shown = promptAssets(tester).single!;
    final shadows = tester.widgetList<PickCard>(find.byType(PickCard));
    expect(shadows.every((c) => c.silhouette), isTrue);
    await tapCard(tester, shown);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets("what's missing (Arabic): look, then find the missing one", (
    tester,
  ) async {
    final (_, voice, _) = await pumpApp(
      tester,
      language: 'ar',
      children: const [('Yaakoub', AgeBand.brightStars)],
    );
    await open(tester, 'غابة الألغاز', 'ماذا اخْتَفى؟', settle: false);
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(PicturePickScreen), findsOneWidget);
    expect(voice.said.last, 'اُنْظُرْ جَيِّدًا!');
    final group = promptAssets(tester);
    expect(group, hasLength(5));

    await tester.pump(lookTime);
    await tester.pump(const Duration(milliseconds: 400));
    expect(voice.said.last, 'ماذا اخْتَفى؟');
    final left = promptAssets(tester);
    expect(left, hasLength(4));
    final missing = tester
        .widgetList<PickCard>(find.byType(PickCard))
        .firstWhere(
          (c) =>
              group.contains(c.picture.asset) &&
              !left.contains(c.picture.asset),
        );
    await tapCard(tester, missing.picture.asset);
    await tester.pump(const Duration(seconds: 3));
  });
}
