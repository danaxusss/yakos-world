import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yakos_world/activities/dots/dots.dart';
import 'package:yakos_world/activities/dots/dots_screen.dart';
import 'package:yakos_world/activities/island_games_more.dart';
import 'package:yakos_world/app/app_services.dart';
import 'package:yakos_world/audio/voice.dart';
import 'package:yakos_world/data/app_database.dart';
import 'package:yakos_world/l10n/generated/app_localizations.dart';
import 'package:yakos_world/profiles/age_band.dart';
import 'package:yakos_world/widgets/friend_game_bar.dart';

DotsPack readPack() => DotsPack.fromJson(
  jsonDecode(File('assets/content/dots/ar.json').readAsStringSync())
      as Map<String, dynamic>,
);

/// The first of [seeds] whose game starts with the letter [id].
int seedFor(DotsPack pack, AgeBand band, String id) {
  for (var seed = 0; seed < 200; seed++) {
    final s = DotsSession(pack: pack, band: band, random: Random(seed));
    if (s.target.id == id) return seed;
  }
  fail('No seed starts with $id');
}

void main() {
  setUp(rootBundle.clear);
  final pack = readPack();

  test('all 15 dotted letters, with the right dots and a recorded name', () {
    final letters = {
      for (final shape in pack.shapes)
        for (final l in shape.letters) l.glyph: (l.dots, l.place),
    };
    const above = DotPlace.above;
    const below = DotPlace.below;
    expect(letters, {
      'ب': (1, below),
      'ت': (2, above),
      'ث': (3, above),
      'ج': (1, below),
      'خ': (1, above),
      'ن': (1, above),
      'ذ': (1, above),
      'ز': (1, above),
      'ش': (3, above),
      'ف': (1, above),
      'ق': (2, above),
      'ض': (1, above),
      'ظ': (1, above),
      'غ': (1, above),
      'ي': (2, below),
    });
    for (final shape in pack.shapes) {
      expect(shape.above.y, greaterThan(shape.below.y), reason: shape.base);
      for (final l in shape.letters) {
        expect(
          File('assets/audio/ar/letter_match/${l.id}.mp3').existsSync(),
          isTrue,
          reason: l.id,
        );
      }
    }
  });

  for (final band in [AgeBand.curiousMinds, AgeBand.youngLearners]) {
    test('${band.name}: opens with one shape, no letter twice', () {
      for (var seed = 0; seed < 50; seed++) {
        final s = DotsSession(pack: pack, band: band, random: Random(seed));
        expect(s.rounds, hasLength(pack.rounds));
        final opening = s.rounds.first.$1;
        expect(opening.start, isTrue);
        for (var i = 0; i < opening.letters.length; i++) {
          expect(s.rounds[i].$1, opening);
        }
        final ids = {for (final (_, letter) in s.rounds) letter.id};
        expect(ids, hasLength(s.rounds.length));
        if (band == AgeBand.curiousMinds) {
          expect(s.rounds.every((r) => r.$1.easy), isTrue);
        }
        while (true) {
          expect(s.place(s.target.dots, s.target.place), DotsOutcome.made);
          if (s.isFinished) break;
          s.next();
        }
      }
    });
  }

  test('wrong dots: another letter or none, help after two misses', () {
    const band = AgeBand.youngLearners;
    final s = DotsSession(
      pack: pack,
      band: band,
      random: Random(seedFor(pack, band, 'tha')),
    );
    expect(s.guided, isFalse);
    expect(s.places, DotPlace.values);
    expect(s.showsModel, isFalse);
    expect(s.place(2, DotPlace.above), DotsOutcome.otherLetter);
    expect(s.madeInstead!.id, 'ta');
    expect(s.showsModel, isFalse);
    expect(s.place(3, DotPlace.below), DotsOutcome.noLetter);
    expect(s.madeInstead, isNull);
    expect(s.showsModel, isTrue);
    expect(s.place(3, DotPlace.above), DotsOutcome.made);
    expect(s.firstTry, isFalse);
    expect(s.place(1, DotPlace.above), DotsOutcome.ignored);
    s.next();
    expect(s.firstTry, isTrue);
    expect(s.showsModel, isFalse);
  });

  test('the game is on Letter Garden, in Arabic, for ages 3 to 6', () {
    expect(moreLetterGames, contains(dotsGame));
    expect(dotsGame.isAvailable('ar', AgeBand.curiousMinds), isTrue);
    expect(dotsGame.isAvailable('ar', AgeBand.youngLearners), isTrue);
    expect(dotsGame.isAvailable('ar', AgeBand.littleExplorers), isFalse);
    expect(dotsGame.isAvailable('ar', AgeBand.brightStars), isFalse);
    expect(dotsGame.isAvailable('en', AgeBand.curiousMinds), isFalse);
  });

  Future<RecordingVoice> pumpGame(
    WidgetTester tester, {
    required AgeBand band,
    required String first,
    Size size = const Size(1280, 900),
  }) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final profile = await db.addProfile(name: 'Y', ageBand: band.name);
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
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: DotsScreen(
            pack: pack,
            rounds: 1,
            random: Random(seedFor(pack, band, first)),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return voice;
  }

  Finder card(int dots) =>
      find.byWidgetPredicate((w) => w is DotCard && w.dots == dots);

  testWidgets('ages 3-4: see the letter, tap the right card', (tester) async {
    final voice = await pumpGame(
      tester,
      band: AgeBand.curiousMinds,
      first: 'ba',
    );
    final l10n = lookupAppLocalizations(const Locale('ar'));
    expect(voice.said.last, l10n.dotsGameInstruction('بَاء'));
    expect(find.byKey(const ValueKey('model')), findsOneWidget);
    await tester.tap(card(3));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const ValueKey('placed')), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    expect(find.byKey(const ValueKey('placed')), findsNothing);
    await tester.tap(card(1));
    await tester.pump(const Duration(milliseconds: 100));
    expect(voice.said.last, contains('بَاء'));
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.byType(PlayAgainButton), findsOneWidget);
  });

  testWidgets('ages 4-6: tap then place, or drag; hears what it made', (
    tester,
  ) async {
    final voice = await pumpGame(
      tester,
      band: AgeBand.youngLearners,
      first: 'tha',
    );
    final l10n = lookupAppLocalizations(const Locale('ar'));
    expect(find.byKey(const ValueKey('model')), findsNothing);
    // A place before any card: nothing breaks.
    await tester.tap(find.byKey(const ValueKey(DotPlace.above)));
    await tester.pump();
    expect(find.byKey(const ValueKey('placed')), findsNothing);
    await tester.tap(card(2));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey(DotPlace.above)));
    await tester.pump(const Duration(milliseconds: 100));
    expect(voice.said.last, startsWith(l10n.dotsGameMadeOther('تَاء')));
    await tester.pump(const Duration(seconds: 2));
    final from = tester.getCenter(card(3));
    final to = tester.getCenter(find.byKey(const ValueKey(DotPlace.above)));
    await tester.dragFrom(from, to - from);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.byType(PlayAgainButton), findsOneWidget);
  });

  for (final size in const [Size(360, 640), Size(640, 360), Size(1280, 900)]) {
    testWidgets('fits $size with big cards', (tester) async {
      await pumpGame(
        tester,
        band: AgeBand.youngLearners,
        first: 'jim',
        size: size,
      );
      expect(tester.takeException(), isNull);
      for (final dots in [1, 2, 3]) {
        final rect = tester.getRect(card(dots));
        expect(rect.width, greaterThanOrEqualTo(72));
        expect((Offset.zero & size).contains(rect.topLeft), isTrue);
        expect((Offset.zero & size).contains(rect.bottomRight), isTrue);
      }
    });
  }
}
