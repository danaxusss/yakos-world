import 'dart:io';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakos_world/activities/build_word/build_word.dart';
import 'package:yakos_world/activities/build_word/build_word_screen.dart';
import 'package:yakos_world/activities/island_games_more.dart';
import 'package:yakos_world/profiles/age_band.dart';

import '../widgets/app_test.dart' show pumpApp;
import '../widgets/creative_islands_test.dart' show open;

BuildWord word(String text) =>
    BuildWord(id: 'x', word: text, picture: '', clip: '');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(rootBundle.clear);

  test('letters take the shape they have in the word', () {
    final door = word('بَاب');
    expect(door.parts, ['بَ', 'ا', 'ب']);
    expect([for (var i = 0; i < 3; i++) door.shape(i)], ['بـ', 'ـا', 'ب']);
    final sun = word('شَمْس');
    expect([for (var i = 0; i < 3; i++) sun.shape(i)], ['شـ', 'ـمـ', 'ـس']);
    // د and ر never reach the next letter.
    final monkey = word('قِرْد');
    expect([for (var i = 0; i < 3; i++) monkey.shape(i)], ['قـ', 'ـر', 'د']);
    expect(word('قِطَّة').parts, ['قِ', 'طَّ', 'ة']);
  });

  test('a half-built word reaches out only when its letter joins', () {
    final door = word('بَاب');
    expect(door.built(0), '');
    expect(door.built(1), 'بَـ');
    expect(door.built(2), 'بَا');
    expect(door.built(3), 'بَاب');
  });

  test('every word has its picture, clips and letter names', () async {
    final pack = await BuildWordPack.load();
    expect(pack.words.map((w) => w.id).toSet(), hasLength(pack.words.length));
    for (final w in pack.words) {
      expect(File(w.picture).existsSync(), isTrue, reason: w.picture);
      expect(File(w.clip).existsSync(), isTrue, reason: w.clip);
      expect(w.length, inInclusiveRange(3, 5), reason: w.word);
      expect(w.word, isNot(matches('ل[\u064B-\u0652]*[اأإآ]')));
      for (var i = 0; i < w.length; i++) {
        expect(pack.letters, contains(w.letter(i)), reason: w.word);
      }
    }
    for (final l in pack.letters.values) {
      expect(File(l.clip).existsSync(), isTrue, reason: l.clip);
    }
  });

  test('every round can be won, in every level', () async {
    final pack = await BuildWordPack.load();
    for (final band in [AgeBand.youngLearners, AgeBand.brightStars]) {
      final level = BuildWordLevel.of(band);
      for (var seed = 0; seed < 60; seed++) {
        final s = BuildWordSession(
          pack: pack,
          level: level,
          random: Random(seed),
        );
        expect(s.words.toSet(), hasLength(level.lengths.length));
        while (true) {
          expect(s.tiles, hasLength(s.word.length + level.extraLetters));
          while (!s.isBuilt) {
            final need = s.word.letter(s.placed);
            // The last tile with that letter: a twin may be out of shape.
            final tile = s.tiles.lastWhere((t) => !t.used && t.letter == need);
            final at = s.placed;
            expect(s.place(tile), isNot(PlaceOutcome.notThisOne));
            if (level.guided) expect(tile.label, s.word.shape(at));
          }
          if (s.isFinished) break;
          s.next();
        }
        expect(s.finishedRounds, level.lengths.length);
      }
    }
  });

  test('a wrong letter goes back; two misses give a hint', () async {
    final pack = BuildWordPack(
      letters: (await BuildWordPack.load()).letters,
      words: [word('بَاب')],
    );
    final s = BuildWordSession(
      pack: pack,
      level: const BuildWordLevel(lengths: [3], guided: true),
      random: Random(1),
    );
    final alif = s.tiles.firstWhere((t) => t.letter == 'ا');
    expect(s.place(alif), PlaceOutcome.notThisOne);
    expect(s.hint, isNull);
    s.place(alif);
    expect(s.hint!.letter, 'ب');
    expect(s.placed, 0);
    // The end shape is dropped first: it swaps with the start shape.
    final end = s.tiles.firstWhere((t) => t.label == 'ب');
    expect(s.place(end), PlaceOutcome.joined);
    expect(end.label, 'بـ');
    expect(s.hint, isNull);
    expect(s.place(alif), PlaceOutcome.joined);
    final last = s.tiles.firstWhere((t) => !t.used);
    expect(last.label, 'ب');
    expect(s.place(last), PlaceOutcome.finished);
    expect(s.place(last), PlaceOutcome.ignored);
  });

  test('only in Arabic, from age 4', () {
    expect(moreLetterGames, contains(buildTheWord));
    expect(buildTheWord.isAvailable('ar', AgeBand.youngLearners), isTrue);
    expect(buildTheWord.isAvailable('ar', AgeBand.brightStars), isTrue);
    expect(buildTheWord.isAvailable('ar', AgeBand.curiousMinds), isFalse);
    expect(buildTheWord.isAvailable('en', AgeBand.brightStars), isFalse);
  });

  for (final (name, size) in [
    ('tablet', const Size(1280, 800)),
    ('phone on its side', const Size(844, 390)),
    ('phone upright', const Size(390, 844)),
  ]) {
    for (final band in [AgeBand.youngLearners, AgeBand.brightStars]) {
      testWidgets('$name, ${band.name}: drag and tap a word together', (
        tester,
      ) async {
        final (_, voice, _) = await pumpApp(
          tester,
          language: 'ar',
          children: [('Yaakoub', band)],
        );
        await open(tester, 'حديقة الحروف', 'رَكِّبِ الْكَلِمَة');
        expect(find.byType(BuildWordScreen), findsOneWidget);
        tester.view.physicalSize = size;
        await tester.pumpAndSettle();
        final pack = await tester.runAsync(BuildWordPack.load);
        final w = pack!.words.firstWhere(
          (w) => voice.said.last.endsWith(w.word),
        );
        final guided = band == AgeBand.youngLearners;
        for (var i = 0; i < w.length; i++) {
          final tile = find.text(guided ? w.shape(i) : w.letter(i)).last;
          if (i == 0) {
            await tester.drag(
              tile,
              tester.getCenter(find.bySemanticsLabel('ضَعِ الْحَرْفَ هُنا')) -
                  tester.getCenter(tile),
            );
          } else {
            await tester.tap(tile);
          }
          await tester.pump(const Duration(milliseconds: 600));
          expect(voice.said.last, startsWith(pack.letters[w.letter(i)]!.say));
        }
        expect(voice.said.last, contains('${w.word}!'));
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();
        expect(voice.said.last, isNot(contains(w.word)));
      });
    }
  }
}
