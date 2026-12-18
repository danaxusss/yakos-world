import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yakos_world/activities/story/story_activities.dart';
import 'package:yakos_world/activities/story/story_objects.dart';
import 'package:yakos_world/activities/story/story_pack.dart';
import 'package:yakos_world/activities/story/story_strings.dart';

Map<String, dynamic> readJson(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

Story readStory(String id) => Story.fromJson(readJson(Story.assetPathOf(id)));

void main() {
  final arbs = {
    for (final lang in ['en', 'ar', 'fr'])
      lang: readJson('lib/l10n/app_$lang.arb'),
  };
  final packs = Directory('assets/content/stories')
      .listSync()
      .whereType<File>()
      .where((f) => f.path.endsWith('.json'))
      .map((f) => f.uri.pathSegments.last.replaceAll('.json', ''))
      .toSet();

  test('every pack is on the island, and every story has a pack', () {
    expect(packs, storyInfos.map((i) => i.id).toSet());
    expect(packs, hasLength(4));
  });

  for (final info in storyInfos) {
    group(info.id, () {
      final story = readStory(info.id);

      test('matches its card', () {
        expect(story.id, info.id);
        expect(story.titleKey, info.titleKey);
        expect(story.cousin, info.cousin.name);
        expect(story.reviewed, isFalse, reason: 'waits for review');
        expect(story.pages.length, inInclusiveRange(5, 6));
      });

      test('every picture exists', () {
        for (final asset in story.assets) {
          expect(File(asset).existsSync(), isTrue, reason: asset);
        }
        for (final key in story.objectKeys) {
          expect(storyObjects, contains(key), reason: key);
        }
        for (final page in story.pages) {
          expect(storyScenes, contains(page.scene), reason: page.id);
        }
      });

      test('every message exists in every language', () {
        for (final key in story.messageKeys) {
          expect(storyStrings, contains(key), reason: key);
          for (final MapEntry(key: lang, value: arb) in arbs.entries) {
            expect(arb[key], isA<String>(), reason: '$key in $lang');
            expect(arb[key], isNotEmpty, reason: '$key in $lang');
          }
        }
        for (final page in story.pages) {
          final words = (arbs['en']![page.line] as String).split(' ');
          expect(words.length, lessThanOrEqualTo(8), reason: page.line);
        }
      });

      test('children do things: every page has something to tap', () {
        final types = story.pages.map((p) => p.interaction.type).toSet();
        expect(types, contains(StoryInteractionType.choose));
        expect(types, contains(StoryInteractionType.tap));
        for (final page in story.pages) {
          for (final c in page.characters) {
            expect(c.tap, isNot(c.picture), reason: '${page.id} ${c.who}');
          }
        }
      });
    });
  }

  test('the story key map only names story keys that exist', () {
    for (final key in storyStrings.keys) {
      expect(key, startsWith('story'));
      for (final arb in arbs.values) {
        expect(arb, contains(key));
      }
    }
  });
}
