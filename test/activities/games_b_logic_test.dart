import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:yakos_world/activities/art/stamp_screen.dart';
import 'package:yakos_world/activities/art/stamps.dart';
import 'package:yakos_world/activities/music/loud_quiet.dart';
import 'package:yakos_world/activities/robot/robot_path.dart';
import 'package:yakos_world/activities/scene_choice/scene_choice_pack.dart';
import 'package:yakos_world/activities/scene_choice/scene_choice_session.dart';
import 'package:yakos_world/activities/sort/picture_sort.dart';
import 'package:yakos_world/activities/sort/picture_sort_screen.dart';
import 'package:yakos_world/activities/values/values_activities.dart';
import 'package:yakos_world/activities/zoo/hiding.dart';
import 'package:yakos_world/audio/synth.dart';
import 'package:yakos_world/profiles/age_band.dart';

Map<String, dynamic> readJson(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

const languages = ['en', 'ar', 'fr'];

PictureSortPack homes() =>
    PictureSortPack.fromJson(readJson('assets/content/zoo/homes.json'));

void main() {
  group('Where do I live? (picture sort)', () {
    test('the homes pack has four homes, pictures and three languages', () {
      final pack = homes();
      expect(pack.reviewed, isFalse);
      expect(pack.baskets.map((b) => b.id), ['farm', 'sea', 'jungle', 'sky']);
      for (final b in pack.baskets) {
        for (final lang in languages) {
          expect(b.words[lang], isNotEmpty, reason: '${b.id} $lang');
        }
      }
      for (final t in pack.things) {
        for (final lang in languages) {
          expect(t.words[lang], isNotEmpty, reason: '${t.id} $lang');
        }
        if (t.picture != null) {
          expect(File(t.picture!).existsSync(), isTrue, reason: t.picture);
        } else {
          expect(t.emoji, isNotEmpty);
        }
      }
      expect(
        pack.thingClip('ar', pack.things.first),
        'assets/audio/ar/animals/cow.mp3',
      );
      expect(
        pack.basketClip('fr', pack.basket('sea')),
        'assets/audio/fr/homes/sea.mp3',
      );
    });

    test('a pack with a thing in an unknown basket is refused', () {
      final json = readJson('assets/content/zoo/homes.json');
      (json['items'] as List).add({
        'id': 'penguin',
        'emoji': 'x',
        'basket': 'ice',
        'words': {'en': 'penguin'},
      });
      expect(() => PictureSortPack.fromJson(json), throwsFormatException);
    });

    test('every round gives each basket something to hold', () {
      for (final band in AgeBand.values) {
        final size = pictureSortSizeFor(band);
        for (var seed = 0; seed < 20; seed++) {
          final session = PictureSortSession(
            pack: homes(),
            basketCount: size.baskets,
            thingCount: size.things,
            random: Random(seed),
          );
          final round = session.current;
          expect(round.baskets, hasLength(size.baskets));
          expect(round.things, hasLength(size.things));
          final ids = round.baskets.map((b) => b.id).toSet();
          expect(round.things.map((t) => t.basket).toSet(), ids);
          expect(round.things.map((t) => t.id).toSet(), hasLength(size.things));
        }
      }
    });

    test('little ones get two homes, the oldest all four', () {
      expect(pictureSortSizeFor(AgeBand.littleExplorers).baskets, 2);
      expect(pictureSortSizeFor(AgeBand.brightStars).baskets, 4);
    });

    test('right home sorts; another home is a gentle try again', () {
      final session = PictureSortSession(
        pack: homes(),
        totalRounds: 2,
        random: Random(1),
      );
      final round = session.current;
      final thing = round.things.first;
      final other = round.baskets.firstWhere((b) => b.id != thing.basket);
      final home = round.baskets.firstWhere((b) => b.id == thing.basket);
      expect(session.drop(thing, other), SortOutcome.tryAgain);
      expect(round.missed, contains(thing.id));
      expect(session.drop(thing, home), SortOutcome.sorted);
      expect(session.drop(thing, home), SortOutcome.ignored);
      for (final t in round.waiting) {
        session.drop(t, round.baskets.firstWhere((b) => b.id == t.basket));
      }
      expect(round.isDone, isTrue);
      expect(session.finishedRounds, 1);
      expect(round.inBasket(home), contains(thing));
      session.next();
      expect(session.roundIndex, 1);
      for (final t in session.current.things) {
        session.drop(
          t,
          session.current.baskets.firstWhere((b) => b.id == t.basket),
        );
      }
      expect(session.isFinished, isTrue);
    });

    test('toddlers explore: another home is never a try again', () {
      final session = PictureSortSession(
        pack: homes(),
        errorless: true,
        random: Random(2),
      );
      final thing = session.current.things.first;
      final other = session.current.baskets.firstWhere(
        (b) => b.id != thing.basket,
      );
      expect(session.drop(thing, other), SortOutcome.explored);
    });
  });

  group("Who's hiding?", () {
    test('little ones see more of the animal at first', () {
      final peeks = [for (final b in AgeBand.values) firstPeekFor(b)];
      for (var i = 1; i < peeks.length; i++) {
        expect(peeks[i], lessThan(peeks[i - 1]));
      }
      expect(hidingDifficultyFor(AgeBand.littleExplorers).choices, 2);
      expect(hidingDifficultyFor(AgeBand.brightStars).choices, 4);
    });

    test('each rustle shows more, never all, until it is found', () {
      final peek = Peek(0.6);
      expect(peek.shown, 0.6);
      peek.more();
      expect(peek.shown, closeTo(0.75, 1e-9));
      for (var i = 0; i < 5; i++) {
        peek.more();
      }
      expect(peek.shown, Peek.most);
      expect(peek.isOut, isFalse);
      peek.out();
      expect(peek.shown, 1);
      expect(peek.isOut, isTrue);
    });
  });

  group('Loud and quiet', () {
    test('mode grows with the age band', () {
      expect(loudQuietModeFor(AgeBand.littleExplorers), LoudQuietMode.follow);
      expect(loudQuietModeFor(AgeBand.curiousMinds), LoudQuietMode.follow);
      expect(loudQuietModeFor(AgeBand.youngLearners), LoudQuietMode.listen);
      expect(loudQuietModeFor(AgeBand.brightStars), LoudQuietMode.copy);
      expect(Loudness.quiet.volume, lessThan(Loudness.loud.volume));
    });

    test('one beat a round, never the same three times running', () {
      for (var seed = 0; seed < 30; seed++) {
        final session = LoudQuietSession(
          mode: LoudQuietMode.follow,
          totalRounds: 8,
          random: Random(seed),
        );
        final beats = <Loudness>[];
        while (true) {
          expect(session.pattern, hasLength(1));
          beats.add(session.expected);
          expect(session.tap(session.expected), LoudQuietOutcome.correct);
          if (session.isFinished) break;
          session.next();
        }
        expect(beats, hasLength(8));
        for (var i = 2; i < beats.length; i++) {
          expect(beats[i] == beats[i - 1] && beats[i] == beats[i - 2], isFalse);
        }
      }
    });

    test('the other drum is a try again, or just music for toddlers', () {
      final session = LoudQuietSession(
        mode: LoudQuietMode.follow,
        random: Random(3),
      );
      final other = session.expected == Loudness.loud
          ? Loudness.quiet
          : Loudness.loud;
      expect(session.tap(other), LoudQuietOutcome.tryAgain);
      expect(session.wrongTaps, 1);
      final toddler = LoudQuietSession(
        mode: LoudQuietMode.follow,
        errorless: true,
        random: Random(3),
      );
      expect(toddler.tap(other), LoudQuietOutcome.explored);
      expect(toddler.tap(toddler.expected), LoudQuietOutcome.correct);
      expect(toddler.tap(toddler.expected), LoudQuietOutcome.ignored);
    });

    test('copy mode: patterns of two then three beats, with both drums', () {
      final session = LoudQuietSession(
        mode: LoudQuietMode.copy,
        totalRounds: 4,
        random: Random(4),
      );
      final lengths = <int>[];
      while (true) {
        final pattern = session.pattern;
        lengths.add(pattern.length);
        expect(pattern.toSet(), hasLength(2));
        // A slip in the middle starts the pattern again.
        expect(session.tap(pattern[0]), LoudQuietOutcome.good);
        final wrong = pattern[1] == Loudness.loud
            ? Loudness.quiet
            : Loudness.loud;
        expect(session.tap(wrong), LoudQuietOutcome.tryAgain);
        expect(session.progress, 0);
        for (var i = 0; i < pattern.length - 1; i++) {
          expect(session.tap(pattern[i]), LoudQuietOutcome.good);
        }
        expect(session.tap(pattern.last), LoudQuietOutcome.correct);
        if (session.isFinished) break;
        session.next();
      }
      expect(lengths, [2, 2, 3, 3]);
    });

    test('quiet drum notes are softer', () {
      int peak(Uint8List wav) {
        final data = ByteData.sublistView(wav, 44);
        var most = 0;
        for (var i = 0; i < data.lengthInBytes; i += 2) {
          most = max(most, data.getInt16(i, Endian.little).abs());
        }
        return most;
      }

      final loud = peak(Synth.note(Timbre.drum, 'D3'));
      final quiet = peak(
        Synth.note(Timbre.drum, 'D3', volume: Loudness.quiet.volume),
      );
      expect(quiet, lessThan(loud * 0.3));
      expect(quiet, greaterThan(0));
    });
  });

  group('Stamp a picture', () {
    StampKind kind(String id) =>
        StampKind(id: id, words: {'en': id}, emoji: '*');

    test('the stamp box loads with pictures that exist', () {
      final pack = StampPack.fromJson(readJson(StampPack.assetPath));
      expect(pack.stamps.length, greaterThanOrEqualTo(8));
      for (final s in pack.stamps) {
        for (final lang in languages) {
          expect(s.words[lang], isNotEmpty, reason: '${s.id} $lang');
        }
        if (s.picture != null) {
          expect(File(s.picture!).existsSync(), isTrue, reason: s.picture);
        }
      }
      expect(
        pack.stamps.where((s) => s.friend).map((s) => s.id),
        containsAll(['yako', 'fati', 'jasmine', 'jawhar']),
      );
    });

    test('stamps land on the paper; undo and clear can be undone', () {
      final scene = StampScene(random: Random(1));
      expect(scene.isEmpty, isTrue);
      final star = scene.stamp(kind('star'), const Point(1.4, -0.2));
      expect(star.at, const Point(1.0, 0.0));
      expect(star.angle.abs(), lessThanOrEqualTo(0.25));
      scene.stamp(kind('cat'), const Point(0.5, 0.5), size: 110);
      expect(scene.stamps.map((s) => s.kind.id), ['star', 'cat']);
      expect(scene.stamps.last.size, 110);
      scene.undo();
      expect(scene.stamps.map((s) => s.kind.id), ['star']);
      scene.clear();
      expect(scene.isEmpty, isTrue);
      scene.undo();
      expect(scene.stamps.map((s) => s.kind.id), ['star']);
      scene.undo();
      expect(scene.isEmpty, isTrue);
      expect(scene.canUndo, isFalse);
      scene.undo(); // Nothing left: no crash.
    });

    test('the oldest stamp makes room past the limit', () {
      final scene = StampScene(maxStamps: 3);
      for (final id in ['a', 'b', 'c', 'd']) {
        scene.stamp(kind(id), const Point(0.5, 0.5));
      }
      expect(scene.stamps.map((s) => s.kind.id), ['b', 'c', 'd']);
    });

    test('backgrounds go round; little hands get big stamps', () {
      final scene = StampScene();
      expect(scene.background, StampBackground.meadow);
      expect(scene.nextBackground(), StampBackground.sea);
      expect(scene.nextBackground(), StampBackground.night);
      expect(scene.nextBackground(), StampBackground.meadow);
      expect(
        stampSizeFor(AgeBand.littleExplorers),
        greaterThan(stampSizeFor(AgeBand.brightStars)),
      );
    });
  });

  group('Collect the stars (robot)', () {
    RobotLevel level(List<String> map) =>
        RobotLevel.fromJson({'id': 't', 'map': map});

    test('stars are parsed and every one must be picked up', () {
      final l = level(['S.*', '..*']);
      expect(l.goal, isNull);
      expect(l.stars, {const Point(2, 0), const Point(2, 1)});
      expect(l.targets, l.stars);
      expect(l.shortestPath(), 3);
      final part = runProgram(l, [RobotMove.right, RobotMove.right]);
      expect(part.reachedGoal, isFalse);
      expect(part.collected(l), {const Point(2, 0)});
      final all = runProgram(l, [
        RobotMove.right,
        RobotMove.right,
        RobotMove.down,
        RobotMove.left,
      ]);
      expect(all.reachedGoal, isTrue);
      expect(all.path, hasLength(4), reason: 'Bip stops at the last star');
      expect(all.collected(l, 1), isEmpty);
    });

    test('a map has a goal or stars, not both', () {
      expect(() => level(['S*G']), throwsFormatException);
      expect(() => level(['S..']), throwsFormatException);
    });

    test('the collect pack loads and stars belong in it only', () {
      final pack = RobotPack.fromJson(
        readJson('assets/content/robot/collect.json'),
      );
      expect(pack.mode, RobotMode.collect);
      expect(pack.levels.first.shortestPath(), 2);
      for (final l in pack.levels) {
        expect(l.stars, isNotEmpty);
        expect(l.maxCards, lessThanOrEqualTo(10), reason: l.id);
      }
      expect(
        () => RobotPack.fromJson({
          'id': 'x',
          'mode': 'plan',
          'levels': [
            {
              'id': 'a',
              'map': ['S*'],
            },
          ],
        }),
        throwsFormatException,
      );
    });
  });

  group('Good deeds (values)', () {
    SceneChoicePack deeds() => SceneChoicePack.fromJson(
      readJson('assets/content/values/good_deeds.json'),
    );

    test('every scene is a cousin picture with a good deed', () {
      final pack = deeds();
      expect(pack.reviewed, isFalse);
      final cousins = <String>{};
      for (final s in pack.scenes) {
        expect(s.isStory, isFalse);
        expect(s.character, isNot('yako'));
        cousins.add(s.character);
        expect(File(s.yakoAsset!).existsSync(), isTrue, reason: s.yakoAsset);
      }
      expect(cousins, {'fati', 'jasmine', 'jawhar'});
      for (final c in pack.choices) {
        expect(goodDeedIcons, contains(c.picture));
        for (final lang in languages) {
          expect(c.words[lang], isNotEmpty, reason: '${c.id} $lang');
        }
      }
      expect(
        pack.scenes.map((s) => s.answer).toSet(),
        pack.choices.map((c) => c.id).toSet(),
      );
      expect(
        pack.choiceClip('ar', pack.choice('share')),
        'assets/audio/ar/good_deeds/choice_share.mp3',
      );
    });

    test('Yako scenes still come from his own folder', () {
      final scene = Scene.fromJson({
        'id': 'a',
        'answer': 'b',
        'yako': 'expression_happy',
      });
      expect(scene.yakoAsset, 'assets/characters/yako/expression_happy.png');
    });

    test('toddlers choose between two deeds', () {
      final session = SceneChoiceSession(
        pack: deeds(),
        choices: sceneChoicesFor(AgeBand.littleExplorers),
        errorless: true,
        stories: false,
        random: Random(5),
      );
      expect(session.options, hasLength(2));
      expect(session.options, contains(session.answer));
    });
  });
}
