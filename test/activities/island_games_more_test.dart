import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:yakos_world/activities/feed_camel/feed_camel.dart';
import 'package:yakos_world/activities/letter_balloons/letter_balloons.dart';
import 'package:yakos_world/activities/number_choice/number_train.dart';
import 'package:yakos_world/activities/picture_pick/picture_catalog.dart';
import 'package:yakos_world/activities/picture_pick/picture_pick.dart';
import 'package:yakos_world/activities/tap_choice/tap_choice_session.dart';
import 'package:yakos_world/content/letter_sounds_pack.dart';
import 'package:yakos_world/profiles/age_band.dart';

Map<String, dynamic> readJson(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

PictureCatalog catalog() => PictureCatalog.fromJson(
  memory: readJson(PictureCatalog.memoryPack),
  zoo: readJson(PictureCatalog.zooPack),
  homes: readJson(PictureCatalog.homesPack),
);

LetterSoundsPack letterPack(String lang) =>
    LetterSoundsPack.fromJson(readJson(LetterSoundsPack.assetPath(lang)));

FirstSoundPack firstSoundPack(String lang) =>
    FirstSoundPack.fromJson(readJson(FirstSoundPack.assetPath(lang)));

/// The step between carriages (1 when only one number is shown).
int trainStep(List<int?> cars) {
  final known = [
    for (final (i, n) in cars.indexed)
      if (n != null) (i, n),
  ];
  if (known.length < 2) return 1;
  return (known[1].$2 - known[0].$2) ~/ (known[1].$1 - known[0].$1);
}

void main() {
  group('picture catalogue', () {
    test('holds every memory card and zoo animal once, with its PNG', () {
      final c = catalog();
      expect(c.pictures.length, 31); // Shared animals are kept once.
      expect(c['bee'].category, 'animals');
      expect(c['sun'].category, 'things');
      for (final p in c.pictures) {
        expect(File(p.asset).existsSync(), isTrue, reason: p.asset);
        for (final lang in ['en', 'ar', 'fr']) {
          expect(p.words[lang], isNotEmpty, reason: '${p.id} $lang');
        }
      }
      expect(c['cat'].wordClip('fr'), 'assets/audio/fr/animals/cat.mp3');
      expect(c['moon'].wordClip('ar'), 'assets/audio/ar/memory/moon.mp3');
    });
  });

  group('first sound', () {
    for (final lang in ['en', 'ar', 'fr']) {
      test('$lang pack uses known letters and pictures', () {
        final pack = firstSoundPack(lang);
        final letters = {for (final l in letterPack(lang).items) l.id};
        final c = catalog();
        expect(pack.language, lang);
        for (final MapEntry(:key, :value) in pack.letters.entries) {
          expect(letters, contains(key), reason: key);
          for (final id in value) {
            expect(c.byId(id), isNotNull, reason: id);
          }
        }
      });

      test('$lang rounds have exactly one picture with the letter', () {
        final pack = firstSoundPack(lang);
        final make = firstSoundMaker(pack, letterPack(lang), catalog());
        final random = Random(7);
        for (final band in AgeBand.values) {
          PickRound? previous;
          for (var i = 0; i < 40; i++) {
            final round = make(band, random, previous);
            final letter = (round.prompt as LetterPrompt).letter;
            expect(round.choices, hasLength(pickChoicesFor(band)));
            final starting = round.choices
                .where((p) => pack.letterOf(p.id) == letter.id)
                .toList();
            expect(starting, [round.right]);
            expect(round.skill, '$lang.first_sound.${letter.id}');
            if (previous != null) {
              expect(
                letter.id,
                isNot((previous.prompt as LetterPrompt).letter.id),
              );
            }
            previous = round;
          }
        }
      });
    }

    test('in Arabic the words really start with the letter', () {
      final pack = firstSoundPack('ar');
      final letters = {for (final l in letterPack('ar').items) l.id: l};
      final c = catalog();
      for (final MapEntry(:key, :value) in pack.letters.entries) {
        for (final id in value) {
          expect(c[id].word('ar')[0], letters[key]!.glyph, reason: id);
        }
      }
    });

    test('a picture under two letters is refused', () {
      expect(
        () => FirstSoundPack.fromJson({
          'language': 'en',
          'letters': {
            's': ['sun'],
            't': ['sun'],
          },
        }),
        throwsFormatException,
      );
    });
  });

  group('find the shadow', () {
    test('shadows to choose from, one of them the picture', () {
      final make = shadowMaker(catalog());
      final random = Random(3);
      for (final band in AgeBand.values) {
        PickRound? previous;
        for (var i = 0; i < 30; i++) {
          final round = make(band, random, previous);
          expect(round.silhouettes, isTrue);
          expect(round.choices, hasLength(pickChoicesFor(band)));
          final shown = (round.prompt as PicturePrompt).picture;
          expect(round.right, shown);
          expect(round.skill, 'logic.shadow.${shown.id}');
          if (previous != null) expect(shown, isNot(previous.right));
          previous = round;
        }
      }
    });

    test('from age 4 the other shadows are look-alikes', () {
      final make = shadowMaker(catalog());
      final random = Random(5);
      for (var i = 0; i < 30; i++) {
        final round = make(AgeBand.brightStars, random, null);
        for (final p in round.choices) {
          expect(p.category, round.right.category);
        }
      }
    });
  });

  group("what's missing", () {
    test('toddlers see the empty place; older ones a shuffled group', () {
      final make = missingMaker(catalog());
      final random = Random(11);
      for (final band in AgeBand.values) {
        for (var i = 0; i < 30; i++) {
          final round = make(band, random, null);
          final prompt = round.prompt as GroupPrompt;
          final missing = round.right;
          expect(prompt.group, hasLength(missingGroupSize(band)));
          expect(prompt.group, contains(missing));
          expect(prompt.after, isNot(contains(missing)));
          expect(round.choices, hasLength(pickChoicesFor(band)));
          final keep =
              band == AgeBand.littleExplorers || band == AgeBand.curiousMinds;
          if (keep) {
            final gap = prompt.after.indexOf(null);
            expect(prompt.group[gap], missing);
            expect(prompt.after, hasLength(prompt.group.length));
          } else {
            expect(prompt.after, hasLength(prompt.group.length - 1));
          }
          final stillThere = round.choices
              .where((c) => c != missing && prompt.group.contains(c))
              .length;
          expect(stillThere, band == AgeBand.brightStars ? 1 : 0);
        }
      }
    });
  });

  group('picture pick session', () {
    PickMaker maker() => shadowMaker(catalog());

    test('older children get a gentle retry, then move on', () {
      final session = PicturePickSession(
        makeRound: maker(),
        band: AgeBand.youngLearners,
        totalRounds: 2,
        random: Random(1),
      );
      final wrong = (session.current.answer + 1) % 3;
      expect(session.tap(wrong), TapOutcome.tryAgain);
      expect(session.firstTry, isFalse);
      expect(session.tap(session.current.answer), TapOutcome.correct);
      expect(session.tap(0), TapOutcome.ignored);
      session.next();
      expect(session.firstTry, isTrue);
      expect(session.tap(session.current.answer), TapOutcome.correct);
      expect(session.isFinished, isTrue);
    });

    test('toddlers explore: every tap is a good tap', () {
      final session = PicturePickSession(
        makeRound: maker(),
        band: AgeBand.littleExplorers,
        random: Random(2),
      );
      final other = 1 - session.current.answer;
      expect(session.tap(other), TapOutcome.explored);
      expect(session.tap(session.current.answer), TapOutcome.correct);
    });
  });

  group('number train', () {
    test('one gap, numbers in steps, within 0 to 20', () {
      for (final band in AgeBand.values) {
        final range = numberTrainRange(band);
        for (var target = range.min; target <= range.max; target++) {
          for (var seed = 0; seed < 40; seed++) {
            final cars = trainNumbers(target, seed, band);
            expect(cars.where((n) => n == null), hasLength(1));
            final gap = cars.indexOf(null);
            final step = trainStep(cars);
            final first = target - gap * step;
            for (final (i, n) in cars.indexed) {
              if (n == null) continue;
              expect(n, first + i * step, reason: '$band $target $seed');
              expect(n, inInclusiveRange(0, trainMax));
            }
            if (band == AgeBand.littleExplorers) {
              expect(gap, cars.length - 1);
              expect(cars.first ?? target, 1);
            }
            if (band != AgeBand.brightStars) expect(step, 1);
          }
        }
      }
    });

    test('ages 6–8 sometimes count in twos', () {
      final steps = {
        for (var seed = 0; seed < 40; seed++)
          () {
            final cars = trainNumbers(10, seed, AgeBand.brightStars);
            return trainStep(cars);
          }(),
      };
      expect(steps, {1, 2});
    });

    test('is stable for a seed', () {
      expect(
        trainNumbers(7, 42, AgeBand.youngLearners),
        trainNumbers(7, 42, AgeBand.youngLearners),
      );
    });
  });

  group('feed Jamal', () {
    test('ages 2–4: Jamal eats as soon as the bowl is right', () {
      final session = FeedCamelSession(
        band: AgeBand.littleExplorers,
        totalRounds: 1,
        random: Random(1),
      );
      expect(session.autoFeed, isTrue);
      expect(session.target, inInclusiveRange(1, 3));
      for (var i = 1; i < session.target; i++) {
        expect(session.add(), FeedOutcome.added);
      }
      expect(session.add(), FeedOutcome.fed);
      expect(session.add(), FeedOutcome.ignored);
      expect(session.firstTry, isTrue);
      expect(session.isFinished, isTrue);
    });

    test('from age 4: count, take back, then give', () {
      final session = FeedCamelSession(
        band: AgeBand.youngLearners,
        random: Random(4),
      );
      final n = session.target;
      expect(session.trayCount, n + 3);
      expect(session.give(), FeedOutcome.tooFew);
      for (var i = 0; i <= n; i++) {
        expect(session.add(), FeedOutcome.added);
      }
      expect(session.give(), FeedOutcome.tooMany);
      expect(session.takeBack(), FeedOutcome.removed);
      expect(session.inBowl, n);
      expect(session.give(), FeedOutcome.fed);
      expect(session.firstTry, isFalse);
      session.next();
      expect(session.inBowl, 0);
      expect(session.target, isNot(n));
    });

    test('the tray runs out', () {
      final session = FeedCamelSession(
        band: AgeBand.brightStars,
        random: Random(9),
      );
      for (var i = 0; i < session.trayCount; i++) {
        session.add();
      }
      expect(session.onTray, 0);
      expect(session.add(), FeedOutcome.empty);
      expect(session.trayCount, lessThanOrEqualTo(trayMax));
    });
  });

  group('letter balloons', () {
    test('Arabic letter forms use the tatweel', () {
      expect(arabicLetterForms('ب'), ['ب', 'بـ', 'ـبـ', 'ـب']);
      expect(arabicLetterForms('د'), ['د', 'ـد']);
      expect(arabicLetterForms('أ'), ['أ', 'ـأ']);
    });

    List<LetterItem> letters(String lang) =>
        letterPack(lang).setItems(0).toList();

    test('a right balloon comes up when none is in the sky', () {
      final session = LetterBalloonsSession(
        letters: letters('en'),
        band: AgeBand.curiousMinds,
        random: Random(1),
      );
      for (var i = 0; i < 20; i++) {
        final b = session.nextBalloon(targetsVisible: 0);
        expect(b.letter, session.target);
        expect(b.glyph, session.target.glyph);
      }
      final kinds = {
        for (var i = 0; i < 50; i++)
          session.nextBalloon(targetsVisible: 1).letter.id,
      };
      expect(kinds, {session.target.id, ...session.others.map((l) => l.id)});
      expect(session.others, hasLength(otherLettersFor(AgeBand.curiousMinds)));
    });

    test('pop the right ones; others get a gentle retry', () {
      final session = LetterBalloonsSession(
        letters: letters('en'),
        band: AgeBand.youngLearners,
        totalRounds: 2,
        random: Random(2),
      );
      BalloonLetter balloonOf(LetterItem l) =>
          BalloonLetter(letter: l, form: l.glyph, serial: 0);
      final first = session.target;
      expect(
        session.tap(balloonOf(session.others.first)),
        BalloonOutcome.tryAgain,
      );
      expect(session.tap(balloonOf(first)), BalloonOutcome.hit);
      expect(session.tap(balloonOf(first)), BalloonOutcome.hit);
      expect(session.tap(balloonOf(first)), BalloonOutcome.roundComplete);
      expect(session.firstTry, isFalse);
      expect(session.tap(balloonOf(first)), BalloonOutcome.ignored);
      session.next();
      expect(session.target, isNot(first));
      expect(session.popped, 0);
      for (var i = 0; i < session.popsNeeded; i++) {
        session.tap(balloonOf(session.target));
      }
      expect(session.isFinished, isTrue);
    });

    test('toddlers pop any balloon and hear it', () {
      final session = LetterBalloonsSession(
        letters: letters('fr'),
        band: AgeBand.littleExplorers,
        random: Random(3),
      );
      final other = session.others.single;
      expect(
        session.tap(BalloonLetter(letter: other, form: other.glyph, serial: 1)),
        BalloonOutcome.explored,
      );
      expect(session.popsNeeded, 2);
    });

    test('in Arabic from age 4, right balloons show every letter form', () {
      final session = LetterBalloonsSession(
        letters: letters('ar'),
        band: AgeBand.brightStars,
        letterForms: true,
        random: Random(4),
      );
      final forms = {
        for (var i = 0; i < 80; i++)
          session.nextBalloon(targetsVisible: 0).form,
      };
      expect(forms, arabicLetterForms(session.target.glyph).toSet());
    });
  });
}
