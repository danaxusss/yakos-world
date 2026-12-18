import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yakos_world/activities/art/stamp_screen.dart';
import 'package:yakos_world/activities/music/loud_quiet_screen.dart';
import 'package:yakos_world/activities/robot/robot_screen.dart';
import 'package:yakos_world/activities/scene_choice/scene_choice_pack.dart';
import 'package:yakos_world/activities/scene_choice/scene_choice_screen.dart';
import 'package:yakos_world/activities/sort/picture_sort.dart';
import 'package:yakos_world/activities/sort/picture_sort_screen.dart';
import 'package:yakos_world/activities/zoo/animal_sounds_pack.dart';
import 'package:yakos_world/activities/zoo/hiding_screen.dart';
import 'package:yakos_world/app/app_services.dart';
import 'package:yakos_world/audio/sounds.dart';
import 'package:yakos_world/audio/tone_player.dart';
import 'package:yakos_world/l10n/generated/app_localizations.dart';
import 'package:yakos_world/profiles/age_band.dart';
import 'package:yakos_world/world/world.dart';

import 'app_test.dart' show pumpApp;
import 'creative_islands_test.dart' show open;

Map<String, dynamic> readJson(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

Future<void> wait(WidgetTester tester, [int ms = 600]) async {
  for (var i = 0; i < ms ~/ 100; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

RecordingSounds sounds(WidgetTester tester, Type screen) =>
    AppServices.of(tester.element(find.byType(screen))).sounds
        as RecordingSounds;

const toddler = [('Yaakoub', AgeBand.littleExplorers)];

void main() {
  late RecordingTonePlayer tones;

  setUp(() {
    tones = RecordingTonePlayer();
    createTonePlayer = () => tones;
    rootBundle.clear();
  });

  testWidgets('Where do I live?: pick an animal, drop it in its home', (
    tester,
  ) async {
    final (_, voice, _) = await pumpApp(tester);
    await open(tester, 'Discovery Zoo', 'Where do I live?');
    expect(find.byType(PictureSortScreen), findsOneWidget);
    expect(voice.said.last, 'Where does it live?');

    final pack = PictureSortPack.fromJson(
      readJson('assets/content/zoo/homes.json'),
    );
    final card = tester.widget<SortThingCard>(find.byType(SortThingCard).first);
    expect(tester.getSize(find.byWidget(card)).width, greaterThan(72));
    await tester.tap(find.byWidget(card));
    await tester.pump();
    expect(voice.said.last, card.thing.word('en'));

    final home = pack.basket(card.thing.basket).word('en');
    await tester.tap(find.bySemanticsLabel(home));
    await tester.pump();
    expect(voice.said.last, home);
    expect(sounds(tester, PictureSortScreen).played.last, Sfx.correct);
    expect(find.byType(SortThingCard), findsNWidgets(3));
  });

  testWidgets("Who's hiding?: the bush rustles, the toddler finds it", (
    tester,
  ) async {
    final (_, voice, _) = await pumpApp(tester, children: toddler);
    await open(tester, 'Discovery Zoo', "Who's hiding?", settle: false);
    await tester.pumpAndSettle();
    expect(find.byType(HidingScreen), findsOneWidget);
    expect(voice.said.last, startsWith('Who is hiding? Listen!'));

    final pack = AnimalSoundsPack.fromJson(
      readJson('assets/content/zoo/animal_sounds.json'),
    );
    final bush = tester.widget<Bush>(find.byType(Bush));
    final animal = pack.items.firstWhere((a) => a.pictureAsset == bush.animal);

    await tester.tap(find.byType(Bush));
    await tester.pumpAndSettle();
    expect(voice.said.last, animal.sound('en'));
    expect(tester.widget<Bush>(find.byType(Bush)).shown, greaterThan(0.6));

    await tester.tap(find.bySemanticsLabel(animal.word('en')));
    await tester.pump();
    expect(voice.said.last, '${animal.word('en')}! Great job!');
    expect(tester.widget<Bush>(find.byType(Bush)).out, isTrue);
    await wait(tester, 3000);
    expect(voice.said.last, startsWith('Who is hiding? Listen!'));
  });

  testWidgets('Loud and quiet: a toddler plays the drum Mimi asks for', (
    tester,
  ) async {
    final (_, voice, _) = await pumpApp(tester, children: toddler);
    await open(tester, 'Music Studio', 'Loud and quiet', settle: false);
    await wait(tester);
    expect(find.byType(LoudQuietScreen), findsOneWidget);
    final asked = voice.said.last;
    expect(asked, anyOf('Loud!', 'Quiet!'));
    expect(
      tester.getSize(find.byKey(const ValueKey('drum-quiet'))).width,
      greaterThanOrEqualTo(72),
    );

    final other = asked == 'Loud!' ? 'Quiet!' : 'Loud!';
    await tester.tap(find.bySemanticsLabel(other));
    await tester.pump();
    expect(tones.played, hasLength(1), reason: 'every tap makes music');
    await wait(tester, 1200);
    expect(voice.said.last, asked, reason: 'Mimi gently asks again');

    await tester.tap(find.bySemanticsLabel(asked));
    await tester.pump();
    expect(tones.played.last, asked == 'Loud!' ? 'drum:D3' : 'drum:D3@0.25');
    expect(voice.said.last, 'Great job!');
    await wait(tester, 2500);
  });

  testWidgets('Loud and quiet: older children copy Mimi\'s beats', (
    tester,
  ) async {
    final (_, voice, _) = await pumpApp(
      tester,
      children: const [('Yaakoub', AgeBand.youngLearners)],
    );
    await open(tester, 'Music Studio', 'Loud and quiet', settle: false);
    expect(voice.said.last, 'Listen, then play it on the drums!');
    await wait(tester, 3000);
    expect(tones.played, hasLength(1), reason: 'Mimi plays one beat');
    final loud = tones.played.single == 'drum:D3';
    await tester.tap(find.bySemanticsLabel(loud ? 'Loud!' : 'Quiet!'));
    await tester.pump();
    expect(voice.said.last, 'Great job!');
    await wait(tester, 5000);
  });

  testWidgets('Stamp a picture: pick a stamp, tap to stamp, undo', (
    tester,
  ) async {
    final (_, voice, _) = await pumpApp(tester);
    await open(tester, 'Art Corner', 'Stamp a picture');
    expect(find.byType(StampScreen), findsOneWidget);
    expect(voice.said.last, 'Pick a stamp, then tap the picture!');
    // Home sits in the top corner, as on every other screen.
    expect(tester.getRect(find.bySemanticsLabel('Home')).top, lessThan(40));

    final paper = find.bySemanticsLabel('Drawing paper');
    final onPaper = find.descendant(
      of: paper,
      matching: find.byType(StampView),
    );
    expect(onPaper, findsNothing);
    await tester.tap(find.bySemanticsLabel('Fati'));
    await tester.pump();
    await tester.tap(paper);
    await tester.tapAt(tester.getCenter(paper) + const Offset(80, 40));
    await tester.pumpAndSettle();
    expect(onPaper, findsNWidgets(2));
    expect(sounds(tester, StampScreen).played.last, Sfx.giggle);

    await tester.tap(find.bySemanticsLabel('Undo'));
    await tester.pumpAndSettle();
    expect(onPaper, findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Change the background'));
    await tester.pumpAndSettle();
    expect(onPaper, findsOneWidget);
  });

  testWidgets('Collect the stars: Bip picks up both stars', (tester) async {
    final (_, voice, _) = await pumpApp(tester);
    await open(tester, 'Robot Workshop', 'Collect the stars', settle: false);
    expect(find.byType(RobotScreen), findsOneWidget);
    expect(voice.said.last, 'Pick up all the stars, then press play.');
    expect(find.byKey(const ValueKey('robotStar-1-0')), findsOneWidget);

    Finder arrow(String m) => find.byKey(ValueKey('arrow-$m')).last;
    await tester.tap(arrow('right'));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('robotPlay')));
    await wait(tester, 1000);
    expect(voice.said.last, "Almost! Let's try again.");
    expect(
      sounds(tester, RobotScreen).played,
      contains(Sfx.star),
      reason: 'the first star twinkles when picked up',
    );
    await wait(tester, 1500);

    await tester.tap(arrow('right'));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('robotPlay')));
    await wait(tester, 1500);
    expect(voice.said.last, 'Great job!');
    await wait(tester, 2000);
  });

  testWidgets('Good deeds: name what the cousin is doing', (tester) async {
    final (_, voice, _) = await pumpApp(tester, children: toddler);
    await open(tester, 'Values House', 'Good deeds');
    expect(find.byType(SceneChoiceScreen), findsOneWidget);
    expect(voice.said.last, 'What good deed do you see?');

    final pack = SceneChoicePack.fromJson(
      readJson('assets/content/values/good_deeds.json'),
    );
    final shown = tester
        .widgetList<Image>(find.byType(Image))
        .map((i) => i.image)
        .whereType<AssetImage>()
        .map((a) => a.assetName)
        .toSet();
    final scene = pack.scenes.firstWhere((s) => shown.contains(s.yakoAsset));
    final answer = pack.choice(scene.answer).word('en');
    expect(find.byType(SceneChoiceCard), findsNWidgets(2));
    await tester.tap(find.bySemanticsLabel(answer));
    await tester.pumpAndSettle();
    expect(voice.said.last, "$answer! Yes! That's a good deed!");
  });

  const games = {
    'zoo': ['zoo_homes', 'zoo_hiding'],
    'music': ['loud_quiet'],
    'art': ['stamps'],
    'robots': ['robot_collect'],
    'values': ['values_good_deeds'],
  };
  for (final MapEntry(key: islandId, value: ids) in games.entries) {
    for (final id in ids) {
      testWidgets('$id opens right to left in Arabic', (tester) async {
        final l10n = lookupAppLocalizations(const Locale('ar'));
        await pumpApp(tester, language: 'ar');
        final island = worldIslands.firstWhere((i) => i.id == islandId);
        final entry = island.activities.firstWhere((a) => a.id == id);
        await open(tester, island.name(l10n), entry.title(l10n), settle: false);
        await wait(tester, 2000);
        final home = find.bySemanticsLabel(l10n.homeButton).last;
        expect(Directionality.of(tester.element(home)), TextDirection.rtl);
        expect(tester.takeException(), isNull);
        await tester.tap(home);
        await wait(tester, 3000);
      });
    }
  }
}
