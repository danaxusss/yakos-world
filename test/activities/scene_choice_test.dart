import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:yakos_world/activities/scene_choice/scene_choice_pack.dart';
import 'package:yakos_world/activities/scene_choice/scene_choice_session.dart';
import 'package:yakos_world/profiles/age_band.dart';

Map<String, dynamic> choice(String id) => {
  'id': id,
  'words': {'en': id, 'ar': id, 'fr': id},
};

SceneChoicePack makePack() => SceneChoicePack.fromJson({
  'id': 'test',
  'review': 'pending native-speaker review',
  'choices': [
    for (final id in ['a', 'b', 'c', 'd', 'e']) choice(id),
  ],
  'scenes': [
    {'id': 'p1', 'yako': 'expression_happy', 'answer': 'a'},
    {'id': 'p2', 'yako': 'expression_sad', 'answer': 'b'},
    {
      'id': 's1',
      'icon': 'tower',
      'answer': 'c',
      'reveal': 'expression_sad',
      'prompt': {'en': 'A story'},
    },
  ],
});

void main() {
  test('a pack reads choices and scenes, and knows it waits for review', () {
    final pack = makePack();
    expect(pack.reviewed, isFalse);
    expect(pack.choices.map((c) => c.id), ['a', 'b', 'c', 'd', 'e']);
    final story = pack.scenes.last;
    expect(story.isStory, isTrue);
    expect(story.promptText('fr'), 'A story');
    expect(story.yakoAsset, isNull);
    expect(story.revealAsset, 'assets/characters/yako/expression_sad.png');
    expect(pack.scenes.first.revealAsset, pack.scenes.first.yakoAsset);
    expect(pack.sceneClip('ar', story), 'assets/audio/ar/test/s1.mp3');
    expect(
      pack.choiceClip('fr', pack.choice('a')),
      'assets/audio/fr/test/choice_a.mp3',
    );
  });

  test('a pack with a scene answering an unknown choice is rejected', () {
    expect(
      () => SceneChoicePack.fromJson({
        'id': 'x',
        'choices': [choice('a'), choice('b')],
        'scenes': [
          {'id': 's', 'yako': 'expression_happy', 'answer': 'z'},
        ],
      }),
      throwsFormatException,
    );
    expect(
      () => SceneChoicePack.fromJson({
        'id': 'x',
        'choices': [choice('a'), choice('b')],
        'scenes': [
          {'id': 's', 'answer': 'a'},
        ],
      }),
      throwsFormatException,
      reason: 'a scene needs a picture',
    );
  });

  test('more answers as children grow', () {
    expect(AgeBand.values.map(sceneChoicesFor), [2, 3, 4, 4]);
  });

  test('another answer asks to look again; the right one solves', () {
    final s = SceneChoiceSession(
      pack: makePack(),
      rounds: 3,
      choices: 3,
      random: Random(3),
    );
    expect(s.scenes, hasLength(3));
    for (var i = 0; i < 3; i++) {
      expect(s.options, hasLength(3));
      expect(s.options.map((o) => o.id), contains(s.current.answer));
      expect(s.options.map((o) => o.id).toSet(), hasLength(3));
      final other = s.options.firstWhere((o) => o.id != s.current.answer);
      expect(s.tap(other), SceneOutcome.tryAgain);
      expect(s.wrongTaps, 1);
      expect(s.isSolved, isFalse);
      expect(s.tap(s.answer), SceneOutcome.correct);
      expect(s.tap(s.answer), SceneOutcome.ignored);
      if (i < 2) {
        expect(s.isFinished, isFalse);
        s.next();
        expect(s.wrongTaps, 0);
      }
    }
    expect(s.isFinished, isTrue);
  });

  test('toddlers only look at pictures and never hear "try again"', () {
    final s = SceneChoiceSession(
      pack: makePack(),
      choices: 2,
      errorless: true,
      stories: false,
      random: Random(1),
    );
    expect(s.scenes.where((scene) => scene.isStory), isEmpty);
    expect(s.scenes, hasLength(2));
    final other = s.options.firstWhere((o) => o.id != s.current.answer);
    expect(s.tap(other), SceneOutcome.explored);
    expect(s.isSolved, isFalse);
    expect(s.tap(s.answer), SceneOutcome.correct);
  });
}
