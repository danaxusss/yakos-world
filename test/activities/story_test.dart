import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:yakos_world/activities/story/story_pack.dart';
import 'package:yakos_world/activities/story/story_session.dart';
import 'package:yakos_world/profiles/age_band.dart';

Map<String, dynamic> ch(String who, [String tap = 'expression_laughing']) => {
  'who': who,
  'picture': 'expression_happy',
  'tap': tap,
};

Map<String, dynamic> storyJson({List<Map<String, dynamic>>? pages}) => {
  'id': 'test',
  'titleKey': 'storyTestTitle',
  'cousin': 'fati',
  'review': 'pending native-speaker review',
  'pages':
      pages ??
      [
        {
          'id': 'p1',
          'scene': 'garden',
          'line': 'line1',
          'characters': [ch('fati'), ch('yako', 'pose_jumping')],
        },
        {
          'id': 'p2',
          'line': 'line2',
          'characters': [ch('jawhar'), ch('fati')],
          'interaction': {
            'type': 'choose',
            'options': [
              {
                'id': 'share',
                'picture': 'characters/jawhar/values_sharing_ball',
                'label': 'optShare',
                'kind': true,
                'then': {'jawhar': 'values_sharing_ball'},
              },
              {'id': 'keep', 'picture': 'obj:ball', 'label': 'optKeep'},
              {'id': 'away', 'picture': 'obj:car', 'label': 'optAway'},
            ],
          },
        },
        {
          'id': 'p3',
          'line': 'line3',
          'characters': [ch('jasmine')],
          'interaction': {
            'type': 'count',
            'objects': [
              'obj:lantern',
              'obj:lantern',
              'obj:lantern',
              'obj:lantern',
            ],
            'little': 2,
          },
        },
      ],
};

void main() {
  test('a story reads its pages, keys and pictures', () {
    final story = Story.fromJson(storyJson());
    expect(story.reviewed, isFalse);
    expect(story.pages.map((p) => p.id), ['p1', 'p2', 'p3']);
    expect(story.pages[1].scene, 'garden', reason: 'garden is the default');
    expect(story.pages.first.interaction.type, StoryInteractionType.tap);
    expect(story.messageKeys, {
      'storyTestTitle',
      'line1',
      'line2',
      'line3',
      'storyKindPraise',
      'optShare',
      'optKeep',
      'optAway',
    });
    expect(
      story.assets,
      containsAll([
        'assets/characters/fati/app_avatar.png',
        'assets/characters/yako/pose_jumping.png',
        'assets/characters/jawhar/values_sharing_ball.png',
      ]),
    );
    expect(story.objectKeys, {'ball', 'car', 'lantern'});
    expect(const StoryPicture('obj:ball').asset, isNull);
    expect(
      const StoryPicture('pictures/noor/kind/keep').asset,
      'assets/pictures/noor/kind/keep.png',
    );
    expect(Story.assetPathOf('x'), 'assets/content/stories/x.json');
  });

  test('broken packs are rejected', () {
    Map<String, dynamic> page(Map<String, dynamic> extra) => {
      'id': 'p',
      'line': 'l',
      'characters': [ch('fati')],
      ...extra,
    };
    for (final (reason, pages) in [
      ('no pages', <Map<String, dynamic>>[]),
      (
        'unknown character',
        [
          page({
            'characters': [ch('bob')],
          }),
        ],
      ),
      (
        'no characters',
        [
          page({'characters': []}),
        ],
      ),
      (
        'same character twice',
        [
          page({
            'characters': [ch('fati'), ch('fati')],
          }),
        ],
      ),
      (
        'no kind choice',
        [
          page({
            'interaction': {
              'type': 'choose',
              'options': [
                {'id': 'a', 'picture': 'obj:ball', 'label': 'a'},
                {'id': 'b', 'picture': 'obj:car', 'label': 'b'},
              ],
            },
          }),
        ],
      ),
      (
        'choice shows someone absent',
        [
          page({
            'interaction': {
              'type': 'choose',
              'options': [
                {
                  'id': 'a',
                  'picture': 'obj:ball',
                  'label': 'a',
                  'kind': true,
                  'then': {'jawhar': 'pose_waving'},
                },
                {'id': 'b', 'picture': 'obj:car', 'label': 'b'},
              ],
            },
          }),
        ],
      ),
      (
        'little count too big',
        [
          page({
            'interaction': {
              'type': 'count',
              'objects': ['obj:ball'],
              'little': 3,
            },
          }),
        ],
      ),
      (
        'unknown interaction',
        [
          page({
            'interaction': {'type': 'dance'},
          }),
        ],
      ),
      ('duplicate page ids', [page({}), page({})]),
    ]) {
      expect(
        () => Story.fromJson(storyJson(pages: pages)),
        throwsFormatException,
        reason: reason,
      );
    }
  });

  test('ages 2-4 get the gentle story', () {
    expect(AgeBand.values.map(storyIsLittle), [true, true, false, false]);
  });

  test('older children: tap, choose kindly, count, then the end', () {
    final s = StorySession(Story.fromJson(storyJson()), random: Random(1));
    expect(s.isFirstPage, isTrue);
    expect(s.pageDone, isFalse);
    expect(s.next(), isFalse, reason: 'do the page first');
    expect(s.back(), isFalse);

    expect(s.pictureOf(1), 'expression_happy');
    s.tapCharacter(1);
    expect(s.pictureOf(1), 'pose_jumping');
    expect(s.pageDone, isTrue);
    s.tapCharacter(1);
    expect(s.pictureOf(1), 'expression_happy', reason: 'taps toggle');
    expect(s.next(), isTrue);

    expect(s.options, hasLength(3));
    s.tapCharacter(0);
    expect(s.pageDone, isFalse, reason: 'tapping does not choose');
    final keep = s.options.firstWhere((o) => o.id == 'keep');
    expect(s.choose(keep), StoryChoiceOutcome.thinkAgain);
    expect(s.wrongChoices, 1);
    expect(s.pageDone, isFalse);
    final share = s.options.firstWhere((o) => o.kind);
    expect(s.choose(share), StoryChoiceOutcome.kind);
    expect(s.chosen, same(share));
    expect(s.pictureOf(0), 'values_sharing_ball');
    expect(s.pictureOf(1), 'expression_happy');
    expect(s.choose(keep), StoryChoiceOutcome.ignored);
    expect(s.next(), isTrue);

    expect(s.countObjects, hasLength(4));
    expect(s.countTap(2), 1);
    expect(s.countTap(2), isNull, reason: 'counted once');
    expect(s.countTap(0), 2);
    expect(s.countTap(1), 3);
    expect(s.isFinished, isFalse);
    expect(s.countTap(3), 4);
    expect(s.isLastPage, isTrue);
    expect(s.isFinished, isTrue);
    expect(s.next(), isFalse);

    expect(s.back(), isTrue);
    expect(s.pageDone, isTrue, reason: 'pages remember what was done');
    expect(s.pictureOf(0), 'values_sharing_ball');
  });

  test('little ones: two pictures, the kind way is shown, fewer to count', () {
    final s = StorySession(
      Story.fromJson(storyJson()),
      little: true,
      random: Random(2),
    );
    s.tapCharacter(0);
    s.next();
    expect(s.options, hasLength(2));
    expect(s.options.where((o) => o.kind), hasLength(1));
    final other = s.options.firstWhere((o) => !o.kind);
    expect(s.choose(other), StoryChoiceOutcome.shown);
    expect(s.pageDone, isTrue);
    expect(s.chosen!.kind, isTrue);
    expect(s.pictureOf(0), 'values_sharing_ball');
    s.next();
    expect(s.countObjects, hasLength(2));
    s.countTap(0);
    s.countTap(1);
    expect(s.isFinished, isTrue);
  });
}
