import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yakos_world/activities/rhymes/rhyme_pack.dart';
import 'package:yakos_world/activities/rhymes/rhymes_screen.dart';
import 'package:yakos_world/content/letter_sounds_pack.dart';

import '../widgets/app_test.dart' show pumpApp;
import '../widgets/creative_islands_test.dart' show open;

RhymePack readPack(String language) => RhymePack.fromJson(
  jsonDecode(File(RhymePack.assetPathOf(language)).readAsStringSync())
      as Map<String, dynamic>,
);

final RegExp _arabicLetter = RegExp('[\u0621-\u064A]');
final RegExp _tashkeel = RegExp('[\u064B-\u0652]');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final pubspec = File('pubspec.yaml').readAsStringSync();

  setUp(rootBundle.clear);

  for (final language in ['en', 'fr', 'ar']) {
    test('$language rhymes load, and every picture exists', () {
      final pack = readPack(language);
      expect(pack.language, language);
      expect(pack.rhymes.length, greaterThanOrEqualTo(6));
      expect(pack.reviewed, isFalse, reason: 'drafts wait for a review');
      for (final rhyme in pack.rhymes) {
        expect(File(rhyme.picture).existsSync(), isTrue, reason: rhyme.id);
        final folder = rhyme.picture.substring(
          0,
          rhyme.picture.lastIndexOf('/') + 1,
        );
        expect(pubspec, contains('- $folder\n'), reason: folder);
        expect(rhyme.source, isNotEmpty, reason: rhyme.id);
      }
    });
  }

  test('Arabic rhymes carry tashkeel on every line', () {
    for (final rhyme in readPack('ar').rhymes) {
      for (final line in [rhyme.title, ...rhyme.lines]) {
        expect(line, contains(_arabicLetter), reason: line);
        expect(line, contains(_tashkeel), reason: line);
      }
    }
  });

  test('bad packs are rejected', () {
    Map<String, dynamic> rhyme(String id, {List<String>? lines}) => {
      'id': id,
      'title': 'T',
      'picture': 'assets/pictures/memory/star.png',
      'lines': lines ?? ['a', 'b'],
    };
    expect(
      () => RhymePack.fromJson({
        'language': 'en',
        'rhymes': [rhyme('a'), rhyme('a')],
      }),
      throwsFormatException,
    );
    expect(
      () => RhymePack.fromJson({
        'language': 'en',
        'rhymes': [rhyme('a', lines: [])],
      }),
      throwsFormatException,
    );
    expect(
      () => RhymePack.fromJson({'language': 'en', 'rhymes': []}),
      throwsFormatException,
    );
    expect(
      () => Rhyme.fromJson({...rhyme('x'), 'picture': 'star.png'}),
      throwsFormatException,
    );
  });

  test('a read-along lights each line in turn, and taps replay one', () {
    final reading = ReadAlong(readPack('en').rhymes.first);
    expect(reading.current, isNull);
    reading.start();
    expect(reading.current, 0);
    for (var i = 1; i < reading.lineCount; i++) {
      expect(reading.next(), isTrue);
      expect(reading.current, i);
    }
    expect(reading.next(), isFalse);
    expect(reading.finished, isTrue);
    expect(reading.current, isNull);

    reading.tapLine(2);
    expect(reading.current, 2);
    expect(reading.playing, isFalse);
    expect(reading.next(), isFalse, reason: 'a tap reads only that line');
    reading.tapLine(99);
    expect(reading.current, 2);
  });

  test('longer lines stay lit longer, within bounds', () {
    final short = ReadAlong.lineDuration('Ohé !');
    final long = ReadAlong.lineDuration(
      'All the king\'s horses and all the king\'s men',
    );
    expect(long, greaterThan(short));
    expect(short, greaterThanOrEqualTo(const Duration(milliseconds: 1800)));
    expect(
      ReadAlong.lineDuration('word ' * 100),
      const Duration(milliseconds: 9000),
    );
  });

  test('sight words hold every Dolch pre-primer and primer word', () async {
    const dolch = [
      // Pre-primer.
      'a', 'and', 'away', 'big', 'blue', 'can', 'come', 'down', 'find', //
      'for', 'funny', 'go', 'help', 'here', 'i', 'in', 'is', 'it', 'jump',
      'little', 'look', 'make', 'me', 'my', 'not', 'one', 'play', 'red',
      'run', 'said', 'see', 'the', 'three', 'to', 'two', 'up', 'we',
      'where', 'yellow', 'you',
      // Primer.
      'all', 'am', 'are', 'at', 'ate', 'be', 'black', 'brown', 'but',
      'came', 'did', 'do', 'eat', 'four', 'get', 'good', 'have', 'he',
      'into', 'like', 'must', 'new', 'no', 'now', 'on', 'our', 'out',
      'please', 'pretty', 'ran', 'ride', 'saw', 'say', 'she', 'so', 'soon',
      'that', 'there', 'they', 'this', 'too', 'under', 'want', 'was',
      'well', 'went', 'what', 'white', 'who', 'will', 'with', 'yes',
    ];
    expect(dolch.toSet().length, 92);
    final pack = await LetterSoundsPack.load('en', activity: 'sight_words');
    expect(pack.items.map((i) => i.id).toSet(), dolch.toSet());
    var inSets = 0;
    for (var s = 0; s < pack.setCount; s++) {
      inSets += pack.setItems(s).length;
    }
    expect(inSets, 92, reason: 'every word is in a set');
  });

  testWidgets('Rhymes: pick a rhyme, lines are read one by one, tap repeats', (
    tester,
  ) async {
    final (_, voice, _) = await pumpApp(tester);
    await open(tester, 'Music Studio', 'Rhymes', settle: false);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(RhymesScreen), findsOneWidget);
    expect(voice.said.last, "Pick a rhyme, and we'll read it together!");

    final pack = readPack('en');
    final rhyme = pack.rhymes.first;
    await tester.tap(find.byKey(ValueKey('rhyme-${rhyme.id}')));
    await tester.pump();
    expect(voice.said.last, rhyme.title);

    await tester.pump(ReadAlong.lineDuration(rhyme.title));
    expect(voice.said.last, rhyme.lines[0]);
    await tester.pump(ReadAlong.lineDuration(rhyme.lines[0]));
    expect(voice.said.last, rhyme.lines[1]);

    final line = find.widgetWithText(RhymeLine, rhyme.lines[3]);
    expect(tester.getSize(line).height, greaterThanOrEqualTo(72));
    await tester.ensureVisible(line);
    await tester.pump();
    await tester.tap(line);
    await tester.pump();
    expect(voice.said.last, rhyme.lines[3]);
    expect(tester.widget<RhymeLine>(line).lit, isTrue);
    await tester.pump(const Duration(seconds: 10));
    expect(voice.said.last, rhyme.lines[3], reason: 'a tap does not read on');

    // Back to the cards, not out of the activity.
    await tester.tap(find.bySemanticsLabel('Rhymes').first);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(RhymeCard), findsNWidgets(pack.rhymes.length));
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('Rhymes in Arabic read right to left', (tester) async {
    await pumpApp(tester, language: 'ar');
    await open(tester, 'استوديو الموسيقى', 'أناشيد', settle: false);
    await tester.pump(const Duration(milliseconds: 300));
    final context = tester.element(find.byType(RhymesScreen));
    expect(Directionality.of(context), TextDirection.rtl);
    expect(find.byType(RhymeCard), findsNWidgets(readPack('ar').rhymes.length));
    await tester.pump(const Duration(seconds: 2));
  });
}
