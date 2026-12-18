import 'dart:io';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakos_world/activities/drag_match/drag_match.dart';
import 'package:yakos_world/activities/drag_match/letter_match_screen.dart';
import 'package:yakos_world/activities/island_games_more.dart';
import 'package:yakos_world/profiles/age_band.dart';

import '../widgets/app_test.dart' show pumpApp;
import '../widgets/creative_islands_test.dart' show open;

/// The 33 IRCAM letters, in the IRCAM order.
const ircam = [
  'ⴰ', 'ⴱ', 'ⴳ', 'ⴳⵯ', 'ⴷ', 'ⴹ', 'ⴻ', 'ⴼ', 'ⴽ', 'ⴽⵯ', 'ⵀ', //
  'ⵃ', 'ⵄ', 'ⵅ', 'ⵇ', 'ⵉ', 'ⵊ', 'ⵍ', 'ⵎ', 'ⵏ', 'ⵓ', 'ⵔ', //
  'ⵕ', 'ⵖ', 'ⵙ', 'ⵚ', 'ⵛ', 'ⵜ', 'ⵟ', 'ⵡ', 'ⵢ', 'ⵣ', 'ⵥ', //
];

bool isTifinagh(String s) => s.runes.every((r) => r >= 0x2D30 && r <= 0x2D7F);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(rootBundle.clear);

  for (final lang in ['en', 'fr']) {
    test(
      '$lang: all 33 IRCAM letters, matched to their Latin letter',
      () async {
        final pack = await MatchPack.load('tifinagh', lang);
        expect(pack.id, 'tifinagh');
        expect(pack.language, lang);
        expect(pack.forms, isEmpty);
        expect(pack.pairs.map((p) => p.from), ircam);
        expect(pack.pairs.map((p) => p.to).toSet(), hasLength(33));
        expect(pack.pairs.firstWhere((p) => p.from == 'ⴱ').to, 'b');
        expect(pack.pairs.firstWhere((p) => p.from == 'ⵖ').to, 'ɣ');
        for (final p in pack.pairs) {
          expect(p.say, startsWith('y'), reason: p.id);
        }
      },
    );
  }

  test('ar: Tifinagh letters matched to Arabic letters', () async {
    final pack = await MatchPack.load('tifinagh', 'ar');
    expect(pack.pairs.length, greaterThanOrEqualTo(28));
    for (final p in pack.pairs) {
      expect(ircam, contains(p.from), reason: p.id);
      expect(
        p.to.runes.every((r) => r >= 0x0600 && r <= 0x077F),
        isTrue,
        reason: p.id,
      );
      expect(p.say, startsWith('ي'), reason: p.id);
    }
    expect(pack.pairs.firstWhere((p) => p.from == 'ⴳ').to, 'ݣ');
  });

  test('every pack is a draft pending review, from Tifinagh letters', () {
    for (final lang in ['en', 'fr', 'ar']) {
      final text = File('assets/content/tifinagh/$lang.json')
          .readAsStringSync();
      expect(text, contains('"review": "pending'));
      expect(text, contains('IRCAM'));
    }
  });

  test('a board never shows a letter or a partner twice', () async {
    for (final lang in ['en', 'fr', 'ar']) {
      final pack = await MatchPack.load('tifinagh', lang);
      for (var seed = 0; seed < 30; seed++) {
        final s = MatchSession(
          pairs: pack.pairs,
          count: 4,
          random: Random(seed),
        );
        expect(s.sources.map((p) => p.from).toSet(), hasLength(4));
        expect(s.sources.map((p) => p.to).toSet(), hasLength(4));
        expect(s.sources.every((p) => isTifinagh(p.from)), isTrue);
      }
    }
  });

  test('the Tifinagh font is bundled with its licence', () {
    expect(
      File('assets/fonts/NotoSansTifinagh-Regular.ttf').existsSync(),
      isTrue,
    );
    expect(
      File('assets/fonts/NotoSansTifinagh-OFL.txt').readAsStringSync(),
      contains('SIL Open Font License'),
    );
    expect(
      File('pubspec.yaml').readAsStringSync(),
      contains('family: NotoSansTifinagh'),
    );
  });

  test('Tifinagh is in Alphabet Meadow from age 3', () {
    expect(moreLetterGames, contains(tifinaghLetters));
    expect(tifinaghLetters.suits(AgeBand.littleExplorers), isFalse);
    expect(tifinaghLetters.suits(AgeBand.curiousMinds), isTrue);
  });

  testWidgets('drag a Tifinagh letter onto its Latin letter', (tester) async {
    final (_, voice, _) = await pumpApp(tester);
    await open(tester, 'Alphabet Meadow', 'Tifinagh letters');
    expect(find.byType(LetterMatchScreen), findsOneWidget);
    expect(
      voice.said.last,
      'Drag each Tifinagh letter to the letter that sounds the same.',
    );
    final pack = await tester.runAsync(() => MatchPack.load('tifinagh', 'en'));
    final shown = [
      for (final p in pack!.pairs)
        if (find.text(p.from).evaluate().isNotEmpty) p,
    ];
    expect(shown, hasLength(3), reason: 'ages 3–4 match three pairs');
    final pair = shown.first;
    await tester.drag(
      find.text(pair.from),
      tester.getCenter(find.text(pair.to)) -
          tester.getCenter(find.text(pair.from)),
    );
    await tester.pumpAndSettle();
    expect(voice.said.last, startsWith('${pair.say}!'));
  });
}
