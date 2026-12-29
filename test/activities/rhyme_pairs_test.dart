import 'dart:io';
import 'dart:math';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yakos_world/activities/island_games_more.dart';
import 'package:yakos_world/activities/rhyme_pairs/rhyme_pairs.dart';
import 'package:yakos_world/activities/rhyme_pairs/rhyme_pairs_screen.dart';
import 'package:yakos_world/app/app_services.dart';
import 'package:yakos_world/audio/voice.dart';
import 'package:yakos_world/data/app_database.dart';
import 'package:yakos_world/l10n/generated/app_localizations.dart';
import 'package:yakos_world/profiles/age_band.dart';
import 'package:yakos_world/widgets/friend_game_bar.dart';

int rhymeOf(RhymePairsSession s, int i) => s.cards.indexWhere(
  (c) => c != s.cards[i] && c.pair.id == s.cards[i].pair.id,
);

void main() {
  setUp(rootBundle.clear);
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every word has its picture and its recording', () async {
    final pack = await RhymePairsPack.load();
    expect(pack.review, 'pending native-speaker review');
    expect(pack.pairs.length, greaterThanOrEqualTo(11));
    final pubspec = File('pubspec.yaml').readAsStringSync();
    for (final word in pack.pairs.expand((p) => p.words)) {
      for (final path in [word.picture, pack.clip(word)]) {
        expect(File(path).existsSync(), isTrue, reason: path);
        final folder = path.substring(0, path.lastIndexOf('/') + 1);
        expect(pubspec, contains('- $folder\n'), reason: folder);
      }
    }
  });

  test('a pack refuses a wrong ending and a repeated word', () {
    Map<String, dynamic> w(String word, String ending) => {
      'word': word,
      'ending': ending,
      'picture': 'p',
      'clip': 'c',
    };
    Map<String, dynamic> pack(List<Map<String, dynamic>> pairs) => {
      'id': 'x',
      'language': 'en',
      'pairs': pairs,
    };
    expect(
      () => RhymePairsPack.fromJson(
        pack([
          {
            'id': 'at',
            'words': [w('cat', 'at'), w('dog', 'at')],
          },
        ]),
      ),
      throwsFormatException,
    );
    expect(
      () => RhymePairsPack.fromJson(
        pack([
          {
            'id': 'at',
            'words': [w('cat', 'at'), w('hat', 'at')],
          },
          {
            'id': 'at2',
            'words': [w('cat', 'at'), w('mat', 'at')],
          },
        ]),
      ),
      throwsFormatException,
    );
  });

  test('boards never repeat a pair or mix pairs that sound alike', () async {
    final pack = await RhymePairsPack.load();
    for (final band in [AgeBand.youngLearners, AgeBand.brightStars]) {
      for (var seed = 0; seed < 200; seed++) {
        final s = RhymePairsSession(
          pairs: pack.pairs,
          rounds: rhymeRoundsFor(band),
          random: Random(seed),
        );
        final seen = <String>{};
        while (true) {
          expect(s.cards, hasLength(s.rounds[s.roundIndex] * 2));
          final pairs = s.cards.map((c) => c.pair).toSet();
          final near = [for (final p in pairs) ?p.near];
          expect(near.toSet(), hasLength(near.length), reason: '$seed $near');
          for (final p in pairs) {
            expect(seen.add(p.id), isTrue, reason: '${p.id} came back');
          }
          for (var i = 0; i < s.cards.length; i++) {
            if (s.isMatched(s.cards[i])) continue;
            expect(s.tap(i), RhymeOutcome.picked);
            expect(s.tap(rhymeOf(s, i)), RhymeOutcome.matched);
          }
          expect(s.isRoundDone, isTrue);
          if (s.isFinished) break;
          s.next();
        }
        expect(s.finishedRounds, 3);
      }
    }
  });

  test('after a wrong try the first card stays picked', () async {
    final pack = await RhymePairsPack.load();
    final s = RhymePairsSession(
      pairs: pack.pairs,
      rounds: const [2],
      random: Random(1),
    );
    final right = rhymeOf(s, 0);
    final wrong = [1, 2, 3].firstWhere((i) => i != right);
    expect(s.tap(0), RhymeOutcome.picked);
    expect(s.tap(0), RhymeOutcome.repeated);
    expect(s.tap(wrong), RhymeOutcome.different);
    expect(s.picked, 0);
    expect(s.tap(right), RhymeOutcome.matched);
    expect(s.firstTry(s.cards[0].pair), isFalse);
    expect(s.tap(0), RhymeOutcome.ignored);
  });

  test('shown in English from age 4', () {
    expect(rhymePairs.isAvailable('en', AgeBand.youngLearners), isTrue);
    expect(rhymePairs.isAvailable('en', AgeBand.curiousMinds), isFalse);
    expect(rhymePairs.isAvailable('ar', AgeBand.youngLearners), isFalse);
    expect(rhymePairs.isAvailable('fr', AgeBand.youngLearners), isFalse);
  });

  for (final (name, size, band) in [
    ('tablet', const Size(1280, 800), AgeBand.youngLearners),
    ('phone held sideways', const Size(740, 360), AgeBand.brightStars),
    ('phone upright', const Size(390, 844), AgeBand.brightStars),
  ]) {
    testWidgets('a whole game on a $name', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final profile = await db.addProfile(name: 'Y', ageBand: band.name);
      final settings = AppSettings(db, profiles: [profile]);
      final voice = RecordingVoice();
      await tester.pumpWidget(
        AppServices(
          settings: settings,
          db: db,
          voice: voice,
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: RhymePairsScreen(random: Random(4)),
          ),
        ),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();
      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(voice.said.last, l10n.rhymePairsInstruction);

      final pack = (await tester.runAsync(RhymePairsPack.load))!;
      for (var round = 0; round < 3; round++) {
        final shown = {
          for (final v in tester.widgetList<RhymeCardView>(
            find.byType(RhymeCardView),
          ))
            v.word.word,
        };
        expect(shown, hasLength(rhymeRoundsFor(band)[round] * 2));
        final card = tester.getSize(find.byType(RhymeCardView).first);
        expect(card.shortestSide, greaterThanOrEqualTo(72));
        final pairs = pack.pairs
            .where((p) => shown.contains(p.words.first.word))
            .toList();
        Finder of(RhymeWord w) => find.byWidgetPredicate(
          (v) => v is RhymeCardView && v.word.word == w.word,
        );
        if (round == 0) {
          await tester.tap(of(pairs[0].words[0]));
          await tester.pump();
          expect(voice.said.last, pairs[0].words[0].word);
          await tester.tap(of(pairs[1].words[0]));
          await tester.pumpAndSettle();
          expect(voice.said.last, contains(l10n.rhymePairsNoMatch));
          await tester.tap(of(pairs[0].words[0]));
        }
        for (final (i, pair) in pairs.indexed) {
          if (round > 0 || i > 0) await tester.tap(of(pair.words[0]));
          await tester.pump();
          await tester.tap(of(pair.words[1]));
          await tester.pump();
          expect(voice.said.last, contains(l10n.rhymePairsMatch));
        }
        expect(tester.takeException(), isNull);
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();
      }
      expect(find.byType(PlayAgainButton), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
