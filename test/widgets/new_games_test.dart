import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yakos_world/activities/art/colouring.dart';
import 'package:yakos_world/activities/art/colouring_screen.dart';
import 'package:yakos_world/activities/sort/sort_it_screen.dart';
import 'package:yakos_world/activities/zoo/baby_animals.dart';
import 'package:yakos_world/activities/zoo/baby_animals_screen.dart';
import 'package:yakos_world/audio/tone_player.dart';

import 'app_test.dart' show pumpApp;
import 'creative_islands_test.dart' show open;

void main() {
  setUp(() {
    createTonePlayer = RecordingTonePlayer.new;
    rootBundle.clear();
  });

  testWidgets('baby animals: find the mother or the home', (tester) async {
    final (_, voice, _) = await pumpApp(tester);
    await open(tester, 'Discovery Zoo', 'Baby animals', settle: false);
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(BabyAnimalsScreen), findsOneWidget);

    final pack = (await tester.runAsync(BabyAnimalsPack.load))!;
    final asked = voice.said.last;
    final target = pack.pairs.firstWhere(
      (p) => switch (p.kind) {
        PairKind.mother =>
          asked ==
              '${p.the('en')} is looking for its '
                  'mummy. Where is she?',
        PairKind.home => asked == 'Where does ${p.the('en')} live?',
      },
    );
    final card = find.bySemanticsLabel(target.answerWord('en'));
    expect(tester.getSize(card).width, greaterThanOrEqualTo(72));
    await tester.tap(card);
    await tester.pump();
    expect(voice.said.last, '${target.answerWord('en')}! Great job!');
    await tester.pump(const Duration(seconds: 3));
    expect(voice.said.last, isNot(contains('Great job')));
  });

  testWidgets('sort it in Arabic: tap a thing, then its basket', (
    tester,
  ) async {
    final (_, voice, _) = await pumpApp(tester, language: 'ar');
    await open(tester, 'غابة الألغاز', 'رَتِّبِ الأَشْياء');
    expect(find.byType(SortItScreen), findsOneWidget);
    expect(voice.said.last, startsWith('ضَعْ كُلَّ شَيْءٍ'));

    final basket = find.bySemanticsLabel(RegExp('^السَّلَّة: '));
    expect(basket, findsNWidgets(2));
    final label = tester.getSemantics(basket.first).label;
    final name = label.split(': ').last;
    final before = find.bySemanticsLabel(name).evaluate().length;
    expect(before, greaterThanOrEqualTo(1));

    await tester.tap(find.bySemanticsLabel(name).first);
    await tester.pump();
    expect(voice.said.last, name);
    await tester.tap(basket.first);
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(name).evaluate().length, before - 1);
  });

  testWidgets('colouring: pick a colour, fill every part, celebrate', (
    tester,
  ) async {
    final (_, voice, _) = await pumpApp(tester);
    await open(tester, 'Art Corner', 'Colouring');
    expect(find.byType(ColouringScreen), findsOneWidget);
    expect(voice.said.last, 'Choose a picture!');

    await tester.tap(find.bySemanticsLabel('Picture 1'));
    await tester.pumpAndSettle();
    expect(
      voice.said.last,
      'Pick a colour, then tap the picture to colour it in!',
    );

    await tester.tap(find.bySemanticsLabel('blue'));
    await tester.pump();
    expect(voice.said.last, 'blue');

    final paper = find.bySemanticsLabel('Picture to colour');
    final painter =
        tester
                .widget<CustomPaint>(
                  find.descendant(
                    of: paper,
                    matching: find.byType(CustomPaint),
                  ),
                )
                .painter!
            as ColouringPainter;
    final page = painter.session.page;
    final rect = tester.getRect(paper);
    final scale = rect.shortestSide / ColouringPage.size;
    for (final region in page.regions) {
      Offset? point;
      for (var y = 0.5; y < 100 && point == null; y++) {
        for (var x = 0.5; x < 100; x++) {
          if (page.regionAt(Offset(x, y)) == region) {
            point = Offset(x, y);
            break;
          }
        }
      }
      await tester.tapAt(rect.topLeft + point! * scale);
      await tester.pump(const Duration(milliseconds: 400));
      expect(painter.session.fillOf(region.id), const Color(0xFF2F6FD0));
    }
    expect(painter.session.isComplete, isTrue);
    expect(voice.said.last, 'Hooray! You did it!');
    await tester.pump(const Duration(seconds: 6));

    await tester.tap(find.bySemanticsLabel('Next picture'));
    await tester.pumpAndSettle();
    expect(find.byKey(ValueKey(page.id)), findsNothing);

    // Back in the chooser, the first picture keeps its colours.
    await tester.tap(find.bySemanticsLabel('Choose a picture!'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Picture 1'));
    await tester.pumpAndSettle();
    expect(find.byKey(ValueKey(page.id)), findsOneWidget);
    expect(painter.session.isComplete, isTrue);
  });
}
