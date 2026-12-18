import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yakos_world/activities/noor/noor_quiz.dart';
import 'package:yakos_world/activities/noor/noor_quiz_screen.dart';
import 'package:yakos_world/activities/tap_choice/tap_choice_session.dart';
import 'package:yakos_world/profiles/age_band.dart';

import '../widgets/app_test.dart' show pumpApp;
import '../widgets/creative_islands_test.dart' show open;

NoorQuizPack loadPack(String name) => NoorQuizPack.fromJson(
  jsonDecode(File('assets/content/noor/$name.json').readAsStringSync())
      as Map<String, dynamic>,
);

void main() {
  setUp(rootBundle.clear);

  for (final name in ['pillars', 'ramadan_eid', 'creation', 'names_of_allah']) {
    test('$name: pending review, three languages, a picture for each', () {
      final pack = loadPack(name);
      expect(pack.id, name);
      expect(pack.reviewed, isFalse);
      for (final item in pack.items) {
        expect(
          noorQuizPictures,
          contains(item.picture),
          reason: '${item.id} has no placeholder picture',
        );
        final yako = item.yakoAsset;
        if (yako != null) {
          expect(File(yako).existsSync(), isTrue, reason: yako);
        }
        for (final lang in ['en', 'ar', 'fr']) {
          expect(item.name[lang], isNotEmpty, reason: '${item.id} $lang');
          expect(item.fact[lang], isNotEmpty, reason: '${item.id} $lang');
          if (pack.mode == NoorQuizMode.quiz) {
            expect(item.question[lang], isNotEmpty, reason: '${item.id} $lang');
          }
        }
      }
    });
  }

  test('the five pillars are all there, and the Prophet is honoured', () {
    final pack = loadPack('pillars');
    expect(pack.mode, NoorQuizMode.quiz);
    expect(pack.items.map((i) => i.id), [
      'shahada',
      'salah',
      'zakat',
      'sawm',
      'hajj',
    ]);
    final shahada = pack.items.first;
    expect(shahada.factText('en'), contains('peace be upon him'));
    expect(shahada.factText('fr'), contains('paix et bénédictions sur lui'));
    expect(shahada.factText('ar'), contains('صلى الله عليه وسلم'));
    expect(
      pack.questionClip('fr', pack.items[3]),
      'assets/audio/fr/pillars/sawm_question.mp3',
    );
    expect(
      pack.factClip('ar', pack.items[3]),
      'assets/audio/ar/pillars/sawm.mp3',
    );
  });

  test("every creation fact names Allah's creation", () {
    final pack = loadPack('creation');
    expect(pack.mode, NoorQuizMode.discover);
    for (final item in pack.items) {
      expect(item.factText('en'), contains('Allah'));
      expect(item.factText('fr'), contains('Allah'));
      expect(item.factText('ar'), contains('الله'));
    }
  });

  test('beautiful names: Arabic with tashkeel, discover mode', () {
    final pack = loadPack('names_of_allah');
    expect(pack.mode, NoorQuizMode.discover);
    expect(pack.reviewed, isFalse, reason: 'pending scholar review');
    expect(pack.items.length, inInclusiveRange(6, 12));
    final tashkeel = RegExp('[\u064B-\u0652]');
    for (final item in pack.items) {
      final display = item.display!;
      expect(display, startsWith('ال'), reason: item.id);
      expect(tashkeel.hasMatch(display), isTrue, reason: item.id);
      expect(item.nameText('ar'), display);
      expect(item.factText('en'), contains('Allah'));
      expect(item.factText('fr'), contains('Allah'));
      expect(item.factText('ar'), contains('الله'));
    }
  });

  test('any "pending..." review keeps a pack unreviewed', () {
    Map<String, dynamic> pack(String? review) => {
      'id': 'x',
      'mode': 'discover',
      'review': ?review,
      'items': [
        for (final id in ['a', 'b'])
          {
            'id': id,
            'name': {'en': id},
            'fact': {'en': id},
          },
      ],
    };
    expect(NoorQuizPack.fromJson(pack('pending')).reviewed, isFalse);
    expect(
      NoorQuizPack.fromJson(pack('pending scholar review')).reviewed,
      isFalse,
    );
    expect(NoorQuizPack.fromJson(pack('approved')).reviewed, isTrue);
  });

  test('broken packs are rejected', () {
    Map<String, dynamic> item(String id) => {
      'id': id,
      'name': {'en': id},
      'fact': {'en': id},
    };
    expect(
      () => NoorQuizPack.fromJson({
        'id': 'x',
        'mode': 'quiz',
        'items': [item('a'), item('b')],
      }),
      throwsFormatException,
      reason: 'quiz pictures need a question',
    );
    expect(
      () => NoorQuizPack.fromJson({
        'id': 'x',
        'mode': 'discover',
        'items': [item('a'), item('a')],
      }),
      throwsFormatException,
    );
    expect(
      () => NoorQuizPack.fromJson({
        'id': 'x',
        'mode': 'race',
        'items': [item('a'), item('b')],
      }),
      throwsFormatException,
    );
    expect(
      () => NoorQuizItem.fromJson({
        'id': 'a',
        'name': {'en': 'a'},
      }),
      throwsFormatException,
    );
  });

  test('discover: every tap finds a picture, then the game ends', () {
    final pack = loadPack('creation');
    final s = DiscoverSession(pack.items);
    expect(s.tap(pack.items[0]), isTrue);
    expect(s.tap(pack.items[0]), isFalse, reason: 'already found');
    expect(s.foundCount, 1);
    for (final item in pack.items) {
      s.tap(item);
    }
    expect(s.isFinished, isTrue);
    s.reset();
    expect(s.foundCount, 0);
  });

  test('quiz packs work with the tap-choice session', () {
    final pack = loadPack('ramadan_eid');
    final s = TapChoiceSession<NoorQuizItem>(
      items: pack.items,
      totalRounds: pack.rounds,
      random: Random(3),
    );
    final wrong = s.current.choices.firstWhere(
      (c) => c.id != s.current.target.id,
    );
    expect(s.tap(wrong), TapOutcome.tryAgain);
    expect(s.tap(s.current.target), TapOutcome.correct);
  });

  testWidgets('five pillars: hear the question, tap the pillar', (
    tester,
  ) async {
    final pack = loadPack('pillars');
    final (_, voice, _) = await pumpApp(tester);
    await open(tester, 'Noor Garden', 'Five pillars');
    expect(find.byType(NoorQuizScreen), findsOneWidget);
    expect(voice.said.last, startsWith('Listen to Yako'));
    final target = pack.items.firstWhere(
      (i) => voice.said.last.endsWith(i.questionText('en')),
    );
    final wrong = pack.items.firstWhere(
      (i) =>
          i.id != target.id &&
          find.bySemanticsLabel(i.nameText('en')).evaluate().isNotEmpty,
    );
    await tester.tap(find.bySemanticsLabel(wrong.nameText('en')));
    await tester.pumpAndSettle();
    expect(voice.said.last, target.questionText('en'));

    await tester.tap(find.bySemanticsLabel(target.nameText('en')));
    await tester.pumpAndSettle();
    expect(voice.said.last, target.factText('en'));
    expect(find.bySemanticsLabel('Next'), findsOneWidget);
    expect(
      tester.getSize(find.bySemanticsLabel(target.nameText('en'))).width,
      greaterThanOrEqualTo(72),
    );
  });

  testWidgets('Ramadan and Eid in Arabic is right to left', (tester) async {
    final pack = loadPack('ramadan_eid');
    final (_, voice, _) = await pumpApp(
      tester,
      language: 'ar',
      children: const [('Yaakoub', AgeBand.youngLearners)],
    );
    await open(tester, 'حديقة النور', 'رمضان والعيد');
    expect(find.byType(NoorQuizScreen), findsOneWidget);
    final context = tester.element(find.byType(NoorQuizScreen));
    expect(Directionality.of(context), TextDirection.rtl);
    final target = pack.items.firstWhere(
      (i) => voice.said.last.endsWith(i.questionText('ar')),
    );
    await tester.tap(find.bySemanticsLabel(target.nameText('ar')));
    await tester.pumpAndSettle();
    expect(voice.said.last, target.factText('ar'));
    if (target.yakoAsset != null) {
      expect(find.image(AssetImage(target.yakoAsset!)), findsWidgets);
    }
  });

  testWidgets("Allah's creation: toddlers discover every gift", (tester) async {
    final pack = loadPack('creation');
    final (_, voice, _) = await pumpApp(
      tester,
      language: 'fr',
      children: const [('Yaakoub', AgeBand.littleExplorers)],
    );
    await open(tester, 'Le jardin de Noor', "La création d'Allah");
    expect(find.byType(NoorQuizScreen), findsOneWidget);
    expect(voice.said.last, startsWith('Touche chaque cadeau'));
    expect(find.bySemanticsLabel('0 sur 8 trouvés'), findsOneWidget);

    for (final item in pack.items) {
      final card = find.bySemanticsLabel(item.nameText('fr'));
      await tester.ensureVisible(card);
      await tester.pumpAndSettle();
      expect(tester.getSize(card).width, greaterThanOrEqualTo(72));
      await tester.tap(card);
      await tester.pumpAndSettle();
    }
    expect(find.bySemanticsLabel('8 sur 8 trouvés'), findsOneWidget);
    expect(voice.said.last, contains('Alhamdoulillah'));
    expect(find.bySemanticsLabel('Rejouer'), findsOneWidget);
    // Let the celebration finish.
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
  });

  testWidgets('beautiful names in Arabic: discover each name, right to left', (
    tester,
  ) async {
    final pack = loadPack('names_of_allah');
    final (_, voice, _) = await pumpApp(
      tester,
      language: 'ar',
      children: const [('Yaakoub', AgeBand.curiousMinds)],
    );
    await open(tester, 'حديقة النور', 'أسماء الله الحسنى');
    expect(find.byType(NoorQuizScreen), findsOneWidget);
    final context = tester.element(find.byType(NoorQuizScreen));
    expect(Directionality.of(context), TextDirection.rtl);
    expect(voice.said.last, startsWith('اضغط على كل هدية'));
    for (final item in pack.items) {
      final card = find.bySemanticsLabel(item.nameText('ar'));
      await tester.ensureVisible(card);
      await tester.tap(card);
      await tester.pumpAndSettle();
      expect(voice.said.last, startsWith(item.factText('ar')));
      expect(find.text(item.display!), findsOneWidget);
    }
    expect(voice.said.last, endsWith('أحسنت! اكتشفت كل الأسماء.'));
  });
}
