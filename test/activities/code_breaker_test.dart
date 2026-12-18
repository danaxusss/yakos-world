import 'dart:math';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yakos_world/activities/code_breaker/code_breaker.dart';
import 'package:yakos_world/activities/code_breaker/code_breaker_screen.dart';
import 'package:yakos_world/app/app_services.dart';
import 'package:yakos_world/audio/voice.dart';
import 'package:yakos_world/data/app_database.dart';
import 'package:yakos_world/l10n/generated/app_localizations.dart';
import 'package:yakos_world/profiles/age_band.dart';
import 'package:yakos_world/widgets/friend_game_bar.dart';

const r = CodeColour.red;
const b = CodeColour.blue;
const y = CodeColour.yellow;
const g = CodeColour.green;

void main() {
  setUp(rootBundle.clear);

  test('stars for right place, circles for right colour elsewhere', () {
    expect(scoreGuess([r, b, y], [r, b, y]), (stars: 3, circles: 0));
    expect(scoreGuess([r, b, y], [y, r, b]), (stars: 0, circles: 3));
    expect(scoreGuess([r, b, y], [r, y, b]), (stars: 1, circles: 2));
    expect(scoreGuess([r, b, y], [g, g, g]), (stars: 0, circles: 0));
    // Each code peg counts once.
    expect(scoreGuess([r, b, y], [r, r, r]), (stars: 1, circles: 0));
    expect(scoreGuess([r, b, y], [b, b, r]), (stars: 1, circles: 1));
    expect(scoreGuess([r, r, b], [b, r, r]), (stars: 1, circles: 2));
    expect(scoreGuess([r, r, b], [r, b, g]), (stars: 1, circles: 1));
  });

  test('codes use different colours from the round palette', () {
    final random = Random(3);
    for (var n = 0; n < 200; n++) {
      final colours = 3 + n % 2;
      final code = makeCode(random, colours: colours);
      expect(code, hasLength(3));
      expect(code.toSet(), hasLength(3));
      expect(code.every((c) => c.index < colours), isTrue);
    }
    expect(codeColoursFor(0), 3);
    expect(codeColoursFor(1), 3);
    expect(codeColoursFor(2), 4);
  });

  test('building, clearing and checking a guess', () {
    final s = CodeSession(totalRounds: 2, random: Random(1));
    expect(s.palette, [r, b, y]);
    expect(s.check(), isNull); // Nothing to check yet.
    final code = s.code;
    expect(s.pick(code[1]), isTrue);
    expect(s.pick(code[2]), isTrue);
    expect(s.clear(0), isTrue);
    expect(s.current, [null, code[2], null]);
    expect(s.pick(code[0]), isTrue); // Fills the first empty place.
    expect(s.pick(code[1]), isTrue);
    expect(s.pick(g), isFalse); // Full.
    expect(s.check(), (stars: 1, circles: 2));
    expect(s.guesses, hasLength(1));
    expect(s.current, [null, null, null]);
    for (final c in code) {
      s.pick(c);
    }
    expect(s.check(), (stars: 3, circles: 0));
    expect(s.isSolved, isTrue);
    expect(s.finishedRounds, 1);
    expect(s.pick(r), isFalse);
    s.next();
    expect(s.roundIndex, 1);
    expect(s.guesses, isEmpty);
  });

  test('a hint after five tries locks one right colour', () {
    final s = CodeSession(random: Random(8));
    final code = s.code;
    // A guess that is never right: the code reversed shifted by one.
    final wrong = [code[1], code[2], code[0]];
    for (var i = 0; i < 4; i++) {
      for (final c in wrong) {
        s.pick(c);
      }
      s.check();
      expect(s.hintDue, isFalse);
    }
    for (final c in wrong) {
      s.pick(c);
    }
    s.check();
    expect(s.hintDue, isTrue);
    final slot = s.hint()!;
    expect(s.hintDue, isFalse);
    expect(s.hinted, {slot});
    expect(s.current[slot], code[slot]);
    expect(s.clear(slot), isFalse); // A hint stays.
    // Guesses stay unlimited; the hinted peg is kept after a wrong try.
    for (var i = 0; i < 5; i++) {
      while (!s.isFull) {
        s.pick(code[slot] == r ? b : r);
      }
      s.check();
      expect(s.current[slot], code[slot]);
    }
    expect(s.hintDue, isTrue);
    s.hint();
    expect(s.hinted, hasLength(2));
    // Never all three: the child always places the last one.
    for (var i = 0; i < 5; i++) {
      while (!s.isFull) {
        s.pick(g);
      }
      s.check();
    }
    expect(s.hintDue, isFalse);
  });

  test('the third round has four colours', () {
    final s = CodeSession(totalRounds: 3, random: Random(2));
    for (var round = 0; round < 3; round++) {
      expect(s.palette, hasLength(round < 2 ? 3 : 4));
      for (final c in s.code) {
        s.pick(c);
      }
      s.check();
      expect(s.isSolved, isTrue);
      s.next();
    }
    expect(s.isFinished, isTrue);
  });

  for (final locale in [
    const Locale('en'),
    const Locale('ar'),
    const Locale('fr'),
  ]) {
    testWidgets('${locale.languageCode}: guessing until the code is cracked', (
      tester,
    ) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final profile = await db.addProfile(
        name: 'Y',
        ageBand: AgeBand.brightStars.name,
      );
      final settings = AppSettings(db, profiles: [profile]);
      final voice = RecordingVoice();
      tester.view.physicalSize = const Size(420, 860);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final code = CodeSession(totalRounds: 1, random: Random(6)).code;
      await tester.pumpWidget(
        AppServices(
          db: db,
          voice: voice,
          settings: settings,
          child: MaterialApp(
            locale: locale,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: CodeBreakerScreen(random: Random(6), rounds: 1),
          ),
        ),
      );
      for (var i = 0; i < 20 && voice.said.isEmpty; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await tester.pump();
      }
      await tester.pumpAndSettle();
      final l10n = await AppLocalizations.delegate.load(locale);
      expect(voice.said.last, l10n.codeInstruction);
      expect(find.byKey(const ValueKey('colour_green')), findsNothing);
      for (final key in ['slot0', 'check', 'colour_red']) {
        final s = tester.getSize(find.byKey(ValueKey(key)));
        expect(s.width, greaterThanOrEqualTo(72));
      }
      // Slot 0 sits on the start side.
      final s0 = tester.getCenter(find.byKey(const ValueKey('slot0')));
      final s2 = tester.getCenter(find.byKey(const ValueKey('slot2')));
      expect(
        locale.languageCode == 'ar' ? s0.dx > s2.dx : s0.dx < s2.dx,
        isTrue,
      );

      // A wrong guess: the code shifted by one gives three circles.
      for (final c in [code[1], code[2], code[0]]) {
        await tester.tap(find.byKey(ValueKey('colour_${c.name}')));
        await tester.pump();
      }
      await tester.tap(find.byKey(const ValueKey('check')));
      await tester.pump();
      expect(voice.said.last, l10n.codeKeepGoing);
      expect(find.byKey(const ValueKey('feedbackCircle')), findsNWidgets(3));
      expect(find.byKey(const ValueKey('feedbackStar')), findsNothing);

      for (final c in code) {
        await tester.tap(find.byKey(ValueKey('colour_${c.name}')));
        await tester.pump();
      }
      await tester.tap(find.byKey(const ValueKey('check')));
      await tester.pump();
      expect(voice.said.last, l10n.codeSolved);
      expect(find.byKey(const ValueKey('feedbackStar')), findsNWidgets(3));
      await tester.pump(codeRoundPause);
      await tester.pumpAndSettle();
      expect(find.byType(PlayAgainButton), findsOneWidget);
      expect(voice.said.last, l10n.celebration);
    });
  }
}
