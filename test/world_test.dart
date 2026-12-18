import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yakos_world/world/world.dart';

void main() {
  test('island ids are unique and every name and title has an ARB key', () {
    final arb = jsonDecode(
      File('lib/l10n/app_en.arb').readAsStringSync(),
    ) as Map<String, dynamic>;
    final ids = worldIslands.map((i) => i.id).toList();
    expect(ids.toSet().length, ids.length);
    for (final island in worldIslands) {
      expect(arb, contains(island.nameKey), reason: island.id);
      for (final activity in island.activities) {
        expect(arb, contains(activity.titleKey), reason: activity.id);
      }
    }
  });

  test('the letters island is open with letter sounds', () {
    final letters = worldIslands.firstWhere((i) => i.id == 'letters');
    expect(letters.isOpen, isTrue);
    expect(letters.activities.map((a) => a.id), contains('letter_sounds'));
  });
  test(
    'Values House is open with feelings, manners, helping and good deeds',
    () {
      final values = worldIslands.firstWhere((i) => i.id == 'values');
      expect(values.isOpen, isTrue);
      expect(values.activities.map((a) => a.id), [
        'values_feelings',
        'values_manners',
        'values_helping',
        'values_good_deeds',
      ]);
    },
  );

  test('Story Tree is open with four cousin stories', () {
    final stories = worldIslands.firstWhere((i) => i.id == 'stories');
    expect(stories.nameKey, 'storyIslandName');
    expect(stories.activities.map((a) => a.id), [
      'story_fati_apple',
      'story_jawhar_ball',
      'story_jasmine_tidy',
      'story_ramadan_lantern',
    ]);
  });

  test('activities can be limited to some UI languages', () {
    expect(letterSounds.isFor('fr'), isTrue);
    expect(harakat.isFor('ar'), isTrue);
    expect(harakat.isFor('en'), isFalse);
    expect(blending.isFor('en'), isTrue);
    expect(blending.isFor('ar'), isFalse);
    expect(sightWords.isFor('fr'), isFalse);
    expect(syllables.isFor('fr'), isTrue);
    expect(syllables.isFor('en'), isFalse);
  });
}
