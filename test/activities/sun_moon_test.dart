import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yakos_world/activities/island_games_more.dart';
import 'package:yakos_world/activities/sort/lam_word.dart';
import 'package:yakos_world/activities/sort/picture_sort.dart';
import 'package:yakos_world/activities/sort/picture_sort_screen.dart';
import 'package:yakos_world/profiles/age_band.dart';

import '../widgets/app_test.dart' show pumpApp;

PictureSortPack sunMoon() => PictureSortPack.fromJson(
  jsonDecode(File('assets/content/sun_moon/ar.json').readAsStringSync())
      as Map<String, dynamic>,
);

const sunLetters = 'تثدذرزسشصضطظلن';
const shadda = '\u0651';
const sukun = '\u0652';

void main() {
  setUp(rootBundle.clear);

  test('every word is in the right basket and spelled to match', () {
    final pack = sunMoon();
    expect(pack.showsWords, isTrue);
    expect(pack.skill, 'ar.sun_moon');
    for (final thing in pack.things) {
      final word = thing.word('ar');
      final plain = withoutTashkeel(word);
      expect(plain, startsWith('ال'), reason: word);
      final sun = sunLetters.contains(plain[2]);
      expect(thing.basket, sun ? 'sun_letters' : 'moon_letters', reason: word);
      // Sun: a bare lam, then the letter with a shadda. Moon: lam + sukun.
      final (_, lam, rest) = LamWord.split(word);
      expect(lam, sun ? 'ل' : 'ل$sukun', reason: word);
      expect(rest.substring(1, 3).contains(shadda), sun, reason: word);
      expect(File(thing.picture!).existsSync(), isTrue, reason: thing.picture);
      expect(File(pack.thingClip('ar', thing)).existsSync(), isTrue);
    }
    for (final basket in pack.baskets) {
      expect(File(basket.picture!).existsSync(), isTrue);
      expect(File(pack.basketClip('ar', basket)).existsSync(), isTrue);
    }
  });

  test('words do not come back within a game', () {
    for (var seed = 0; seed < 20; seed++) {
      final session = PictureSortSession(
        pack: sunMoon(),
        thingCount: 6,
        random: Random(seed),
      );
      final seen = <String>{};
      while (true) {
        for (final t in session.current.things) {
          expect(seen.add(t.id), isTrue, reason: t.id);
          session.drop(t, session.pack.basket(t.basket));
        }
        if (session.isFinished) break;
        session.next();
      }
      expect(seen, hasLength(18));
    }
  });

  test('only for 6 to 8 year olds playing in Arabic', () {
    expect(sunMoonLetters.isAvailable('ar', AgeBand.brightStars), isTrue);
    expect(sunMoonLetters.isAvailable('ar', AgeBand.youngLearners), isFalse);
    expect(sunMoonLetters.isAvailable('en', AgeBand.brightStars), isFalse);
  });

  for (final size in const [Size(360, 740), Size(740, 360), Size(1280, 800)]) {
    testWidgets('sort a word by ear on ${size.width}x${size.height}', (
      tester,
    ) async {
      final (_, voice, _) = await pumpApp(
        tester,
        language: 'ar',
        children: const [('Yaakoub', AgeBand.brightStars)],
      );
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final context = tester.element(find.byType(Scaffold).first);
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: sunMoonLetters.builder));
      await tester.pumpAndSettle();
      expect(find.byType(SortThingCard), findsNWidgets(6));
      expect(voice.said.last, startsWith('هَلْ تَسْمَعُ'));

      final pack = sunMoon();
      final card = tester.widget<SortThingCard>(
        find.byType(SortThingCard).first,
      );
      expect(card.written, withoutTashkeel(card.thing.word('ar')));
      final right = pack.basket(card.thing.basket);
      final wrong = pack.baskets.firstWhere((b) => b.id != right.id);

      await tester.tap(find.byWidget(card));
      await tester.pump();
      expect(voice.said.last, card.thing.word('ar'));
      await tester.tap(find.bySemanticsLabel(wrong.word('ar')));
      await tester.pumpAndSettle();
      expect(voice.said.last, contains('اِسْمَعْ جَيِّدًا'));
      expect(find.byType(SortThingCard), findsNWidgets(6));

      await tester.tap(
        find.byWidgetPredicate(
          (w) => w is SortThingCard && w.thing.id == card.thing.id,
        ),
      );
      await tester.pump();
      await tester.tap(find.bySemanticsLabel(right.word('ar')));
      await tester.pumpAndSettle();
      expect(voice.said.last, right.word('ar'));
      expect(find.byType(SortThingCard), findsNWidgets(5));
      expect(
        tester.widgetList<LamWord>(find.byType(LamWord)).map((w) => w.lam),
        contains(right.lam),
      );
    });
  }
}
