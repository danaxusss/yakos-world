import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yakos_world/activities/island_games_more.dart';
import 'package:yakos_world/activities/spell_it/spell_it.dart';
import 'package:yakos_world/activities/spell_it/spell_it_screen.dart';
import 'package:yakos_world/app/app_services.dart';
import 'package:yakos_world/audio/voice.dart';
import 'package:yakos_world/data/app_database.dart';
import 'package:yakos_world/l10n/generated/app_localizations.dart';
import 'package:yakos_world/profiles/age_band.dart';
import 'package:yakos_world/widgets/friend_game_bar.dart';

SpellPack readPack() => SpellPack.fromJson(
  jsonDecode(File('assets/content/spell_it/en.json').readAsStringSync())
      as Map<String, dynamic>,
);

/// The tile holding the next letter of the word.
int rightTile(SpellSession s) => [
  for (var i = 0; i < s.tiles.length; i++)
    if (!s.isUsed(i) && s.tiles[i] == s.current.word[s.nextSlot]) i,
].first;

int wrongTile(SpellSession s) => [
  for (var i = 0; i < s.tiles.length; i++)
    if (!s.isUsed(i) && s.tiles[i] != s.current.word[s.nextSlot]) i,
].first;

void main() {
  setUp(rootBundle.clear);
  final pack = readPack();
  const word = SpellWord(
    word: 'bee',
    picture: 'memory/bee',
    clip: 'memory/bee',
  );

  test('every word has its picture, word clip and letter clips', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    for (final w in pack.words) {
      for (final path in [
        w.pictureAsset,
        w.clipAsset('en'),
        for (final l in w.word.split('')) 'assets/audio/en/letter_match/$l.mp3',
      ]) {
        expect(File(path).existsSync(), isTrue, reason: path);
        final folder = path.substring(0, path.lastIndexOf('/') + 1);
        expect(pubspec, contains('- $folder\n'));
      }
    }
    for (final key in ['spellItTitle', 'spellItInstruction']) {
      expect(File('assets/audio/en/ui/$key.mp3').existsSync(), isTrue);
    }
  });

  test('words grow through a game and never repeat', () {
    for (final band in [AgeBand.youngLearners, AgeBand.brightStars]) {
      for (var seed = 0; seed < 30; seed++) {
        final s = SpellSession(
          words: pack.words,
          band: band,
          random: Random(seed),
        );
        final seen = <String>{};
        for (var r = 0; r < 5; r++) {
          final range = spellLengthFor(band, r);
          expect(s.current.word.length, inInclusiveRange(range.min, range.max));
          expect(seen.add(s.current.word), isTrue);
          expect(s.tiles.join(), isNot(s.current.word));
          while (!s.isWordDone) {
            s.place(rightTile(s));
          }
          s.next();
        }
        expect(s.isFinished, isTrue);
      }
    }
  });

  test('a wrong letter is "not yet" and brings a hint', () {
    final s = SpellSession(
      words: const [word],
      band: AgeBand.youngLearners,
      totalRounds: 1,
    );
    expect(s.hintSlot, isNull);
    expect(s.place(wrongTile(s)), SpellOutcome.notYet);
    expect(s.slots, [null, null, null]);
    expect(s.hintSlot, 0);
    expect(s.firstTry, isFalse);
  });

  test('either e of "bee" fits either slot, in any order when dragged', () {
    final s = SpellSession(
      words: const [word],
      band: AgeBand.youngLearners,
      totalRounds: 1,
    );
    final es = [
      for (var i = 0; i < 3; i++)
        if (s.tiles[i] == 'e') i,
    ];
    expect(s.place(es[1], slot: 1), SpellOutcome.placed);
    expect(s.place(es[1]), SpellOutcome.ignored);
    expect(s.place(es[0], slot: 1), SpellOutcome.ignored);
    expect(s.place(es[0], slot: 2), SpellOutcome.placed);
    expect(s.place(s.tiles.indexOf('b')), SpellOutcome.wordDone);
    expect(s.firstTry, isTrue);
  });

  test('bad words are rejected', () {
    for (final bad in ['ab', 'Cat', 'butterfly', 'ice cream']) {
      expect(
        () => SpellWord.fromJson({'word': bad, 'picture': 'x', 'clip': 'y'}),
        throwsFormatException,
      );
    }
  });

  test('the game is in Letter Garden, in English, from ages 4–6', () {
    expect(moreLetterGames, contains(spellIt));
    expect(spellIt.isAvailable('en', AgeBand.youngLearners), isTrue);
    expect(spellIt.isAvailable('en', AgeBand.curiousMinds), isFalse);
    expect(spellIt.isAvailable('ar', AgeBand.brightStars), isFalse);
  });

  // Phone upright, phone sideways, tablet.
  for (final size in const [Size(360, 740), Size(740, 360), Size(1100, 800)]) {
    testWidgets('$size: spell two words by tapping and dragging', (
      tester,
    ) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final profile = await db.addProfile(
        name: 'Y',
        ageBand: AgeBand.brightStars.name,
      );
      final voice = RecordingVoice();
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        AppServices(
          db: db,
          voice: voice,
          settings: AppSettings(db, profiles: [profile]),
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: SpellItScreen(random: Random(4), rounds: 2),
          ),
        ),
      );
      for (var i = 0; i < 50 && voice.said.isEmpty; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await tester.pump();
      }
      await tester.pump();
      // The same words and letters, to know the right answers.
      final twin = SpellSession(
        words: pack.words,
        band: AgeBand.brightStars,
        totalRounds: 2,
        random: Random(4),
      );
      expect(voice.said.last, endsWith(twin.current.word));

      for (var round = 0; round < 2; round++) {
        final spelled = twin.current.word;
        final wrong = wrongTile(twin);
        await tester.tap(find.byKey(ValueKey('tile$wrong')));
        await tester.pump();
        expect(voice.said.last, twin.tiles[wrong]);
        expect(find.byKey(ValueKey('tile$wrong')), findsOneWidget);
        await tester.pump(const Duration(seconds: 1));

        // The last letter first, dragged to its own slot.
        final last = spelled.length - 1;
        final tile = twin.tiles.lastIndexOf(spelled[last]);
        final from = tester.getCenter(find.byKey(ValueKey('tile$tile')));
        final to = tester.getCenter(find.byKey(ValueKey('slot$last')));
        await tester.dragFrom(from, to - from);
        await tester.pump();
        expect(find.byKey(ValueKey('tile$tile')), findsNothing);
        twin.place(tile, slot: last);

        while (!twin.isWordDone) {
          final next = rightTile(twin);
          await tester.tap(find.byKey(ValueKey('tile$next')));
          await tester.pump();
          twin.place(next);
        }
        expect(voice.said.last, contains('$spelled!'));
        await tester.pump(const Duration(seconds: 4));
        twin.next();
      }
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.byType(PlayAgainButton), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
