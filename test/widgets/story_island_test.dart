import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yakos_world/activities/books/book_shelf_screen.dart';
import 'package:yakos_world/activities/story/story_activities.dart';
import 'package:yakos_world/activities/story/story_pack.dart';
import 'package:yakos_world/activities/story/story_screen.dart';
import 'package:yakos_world/activities/story/story_strings.dart';
import 'package:yakos_world/audio/voice.dart';
import 'package:yakos_world/l10n/generated/app_localizations.dart';
import 'package:yakos_world/profiles/age_band.dart';
import 'package:yakos_world/world/island_screen.dart';

import 'app_test.dart' show pumpApp;
import 'creative_islands_test.dart' show open;

Story readStory(String id) => Story.fromJson(
  jsonDecode(File(Story.assetPathOf(id)).readAsStringSync())
      as Map<String, dynamic>,
);

Future<void> tapLabel(WidgetTester tester, String label) async {
  final finder = find.bySemanticsLabel(label).first;
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Plays [story] page by page, as a child would, and checks the narration.
Future<void> playStory(
  WidgetTester tester,
  RecordingVoice voice,
  Story story,
  AppLocalizations l10n, {
  required bool little,
}) async {
  for (final (index, page) in story.pages.indexed) {
    expect(voice.said.last, storyText(l10n, page.line), reason: page.id);
    final interaction = page.interaction;
    switch (interaction.type) {
      case StoryInteractionType.tap:
        final who = page.characters.first.who;
        await tapLabel(
          tester,
          storyText(
            l10n,
            'storyName${who[0].toUpperCase()}${who.substring(1)}',
          ),
        );
      case StoryInteractionType.choose:
        final cards = find.descendant(
          of: find.byType(StoryScreen),
          matching: find.byType(InkWell),
        );
        expect(cards, findsAtLeastNWidgets(2));
        final other = interaction.options.where((o) => !o.kind);
        if (other.isNotEmpty) {
          final shown = find.bySemanticsLabel(
            storyText(l10n, other.first.label),
          );
          expect(shown, findsOneWidget);
          await tapLabel(tester, storyText(l10n, other.first.label));
          if (little) {
            expect(voice.said.last, startsWith(l10n.storyKindShown));
            break;
          }
          expect(voice.said.last, l10n.storyThinkAgain);
        }
        final kind = interaction.options.firstWhere((o) => o.kind);
        await tapLabel(tester, storyText(l10n, kind.label));
        expect(
          voice.said.last,
          startsWith(storyText(l10n, interaction.praise)),
        );
      case StoryInteractionType.count:
        final n = little
            ? interaction.little ?? interaction.objects.length
            : interaction.objects.length;
        expect(find.byKey(const ValueKey('count0')), findsOneWidget);
        expect(find.byKey(ValueKey('count$n')), findsNothing);
        for (var i = 0; i < n; i++) {
          await tester.tap(find.byKey(ValueKey('count$i')));
          await tester.pumpAndSettle();
        }
        expect(voice.said.last, startsWith('$n! ${l10n.praiseGreat}'));
    }
    if (index < story.pages.length - 1) {
      await tapLabel(tester, l10n.nextButton);
    }
  }
}

void main() {
  setUp(rootBundle.clear);

  testWidgets('Story Tree shows a card with a cousin for every story', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.ensureVisible(find.bySemanticsLabel('Story Tree'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Story Tree'));
    await tester.pumpAndSettle();
    final tiles = tester.widgetList<ActivityTile>(find.byType(ActivityTile));
    expect(tiles.map((t) => t.picture).toList(), [
      for (final info in storyInfos) info.picture ?? info.cousin.avatar,
      // The picture-book shelf, with a book cover.
      'assets/pictures/books/i_like_to_read/01.jpg',
    ]);
    for (final tile in tiles) {
      expect(File(tile.picture).existsSync(), isTrue);
    }
    // Lantern night has its own picture, not the same face as Jasmine's
    // other story.
    expect(
      tiles.map((t) => t.picture).toSet(),
      hasLength(storyInfos.length + 1),
    );
    await tester.pump(IslandScreen.helloDelay);
  });

  testWidgets('a story played to the end in English (age 4-6)', (tester) async {
    final (_, voice, _) = await pumpApp(
      tester,
      children: const [('Sara', AgeBand.youngLearners)],
    );
    final en = lookupAppLocalizations(const Locale('en'));
    await open(tester, 'Story Tree', "Fati's apple");
    expect(find.byType(StoryScreen), findsOneWidget);
    // An early tap on the arrow only says the line again.
    await tapLabel(tester, 'Next');
    expect(voice.said.last, 'Fati has a big red apple.');
    expect(find.text('Fati has a big red apple.'), findsOneWidget);

    await playStory(tester, voice, readStory('fati_apple'), en, little: false);
    expect(voice.said.last, contains(en.storyTheEnd));
    expect(find.bySemanticsLabel('Play again'), findsOneWidget);

    // Back a page and forward again: the page remembers.
    await tapLabel(tester, 'Back');
    expect(voice.said.last, 'Yako and Fati eat together. Yum!');
    await tapLabel(tester, 'Next');
    expect(voice.said.last, 'Sharing makes everyone happy!');
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  testWidgets('Picture books opens a shelf of covers in French', (
    tester,
  ) async {
    final (_, voice, _) = await pumpApp(tester, language: 'fr');
    final fr = lookupAppLocalizations(const Locale('fr'));
    await open(tester, fr.storyIslandName, fr.booksTitle);
    expect(find.byType(BookShelfScreen), findsOneWidget);
    expect(voice.said.last, fr.booksPick);
    expect(find.text('J’aime lire'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
  });

  for (final info in storyInfos) {
    testWidgets('${info.id} played to the end in Arabic, right to left', (
      tester,
    ) async {
      final (_, voice, _) = await pumpApp(tester, language: 'ar');
      final ar = lookupAppLocalizations(const Locale('ar'));
      await open(tester, ar.storyIslandName, storyText(ar, info.titleKey));
      expect(find.byType(StoryScreen), findsOneWidget);
      expect(
        Directionality.of(tester.element(find.byType(StoryScreen))),
        TextDirection.rtl,
      );
      await playStory(tester, voice, readStory(info.id), ar, little: true);
      expect(voice.said.last, contains(ar.storyTheEnd));
      expect(find.bySemanticsLabel(ar.playAgainButton), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    });
  }
}
