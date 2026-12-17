import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yakos_world/activities/scene_choice/scene_choice_pack.dart';
import 'package:yakos_world/activities/sequence/sequence_pack.dart';
import 'package:yakos_world/activities/values/feeling_face.dart';
import 'package:yakos_world/activities/values/values_activities.dart';

Map<String, dynamic> readJson(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

SceneChoicePack scenePack(String name) =>
    SceneChoicePack.fromJson(readJson('assets/content/values/$name.json'));

const languages = ['en', 'ar', 'fr'];

void main() {
  for (final name in ['feelings', 'manners']) {
    test('$name: every scene has pictures and three languages', () {
      final pack = scenePack(name);
      expect(pack.reviewed, isFalse);
      expect(
        readJson('assets/content/values/$name.json')['review'],
        'pending native-speaker review',
      );
      for (final c in pack.choices) {
        for (final lang in languages) {
          expect(c.words[lang], isNotEmpty, reason: '${c.id} $lang');
        }
        expect(
          Feeling.byName(c.picture) != null ||
              valuesIcons.containsKey(c.picture),
          isTrue,
          reason: c.picture,
        );
      }
      for (final s in pack.scenes) {
        for (final asset in [s.yakoAsset, s.revealAsset].nonNulls) {
          expect(File(asset).existsSync(), isTrue, reason: '${s.id} $asset');
        }
        if (s.icon != null) {
          expect(valuesIcons, contains(s.icon), reason: s.id);
        }
        if (s.isStory) {
          for (final lang in languages) {
            expect(s.prompt[lang], isNotEmpty, reason: '${s.id} $lang');
          }
        }
      }
      // Every answer is asked at least once.
      expect(
        pack.scenes.map((s) => s.answer).toSet(),
        pack.choices.map((c) => c.id).toSet(),
      );
    });
  }

  test('feelings: every Yako face is a picture scene for toddlers', () {
    final pack = scenePack('feelings');
    final faces = pack.scenes.where((s) => !s.isStory).map((s) => s.yako);
    expect(
      faces,
      containsAll([
        'expression_happy',
        'expression_sad',
        'expression_surprised',
        'expression_sleepy',
        'expression_laughing',
        'expression_thinking',
        'expression_proud',
      ]),
    );
    expect(pack.choices.map((c) => c.id).toSet(), {
      for (final f in Feeling.values) f.name,
    });
    final tower = pack.scenes.firstWhere((s) => s.id == 'tower');
    expect(tower.answer, 'sad');
    expect(tower.promptText('en'), "Yako's tower fell down. How does he feel?");
  });

  test('manners: the five magic words, every scene a story', () {
    final pack = scenePack('manners');
    expect(pack.choices.map((c) => c.id), [
      'please',
      'thank_you',
      'sorry',
      'hello',
      'excuse_me',
    ]);
    expect(pack.scenes.every((s) => s.isStory), isTrue);
    String answerOf(String id) =>
        pack.scenes.firstWhere((s) => s.id == id).answer;
    expect(answerOf('gift'), 'thank_you');
    expect(answerOf('bump'), 'sorry');
    expect(answerOf('toy'), 'please');
  });

  for (final routine in helpingRoutines) {
    test('helping routine ${routine.pack} is complete and pending review', () {
      final pack = SequencePack.fromJson(readJson(routine.assetPath));
      expect(pack.id, routine.pack);
      expect(pack.reviewed, isFalse);
      expect(pack.steps.length, inInclusiveRange(3, 5));
      for (final step in pack.steps) {
        expect(helpingPictures, contains(step.picture), reason: step.id);
        for (final lang in languages) {
          expect(step.words[lang], isNotEmpty, reason: '${step.id} $lang');
        }
      }
    });
  }

  test('helping hands brings each routine in turn', () {
    final seen = {
      for (var i = 0; i < helpingRoutines.length; i++) nextHelpingRoutine(),
    };
    expect(seen, helpingRoutines.toSet());
  });

  test('the island tiles use Yako\'s values pictures', () {
    expect(File(helpingHands.picture).existsSync(), isTrue);
    expect(helpingHands.picture, endsWith('values_sharing.png'));
    expect(magicWords.picture, endsWith('values_giving.png'));
    expect(File(yakoFeelings.picture).existsSync(), isTrue);
  });
}
