import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yakos_world/activities/art/drawing.dart';
import 'package:yakos_world/activities/art/drawing_screen.dart';
import 'package:yakos_world/activities/music/echo_screen.dart';
import 'package:yakos_world/activities/music/music_pad_screen.dart';
import 'package:yakos_world/activities/music/song_box_screen.dart';
import 'package:yakos_world/activities/shapes/color_shape_screen.dart';
import 'package:yakos_world/activities/zoo/animal_sounds_screen.dart';
import 'package:yakos_world/app/app_services.dart';
import 'package:yakos_world/audio/sounds.dart';
import 'package:yakos_world/audio/tone_player.dart';
import 'package:yakos_world/profiles/age_band.dart';

import 'app_test.dart' show pumpApp;

/// Opens [activity] on [island]; the map and island scroll, so make each
/// visible before tapping.
Future<void> open(
  WidgetTester tester,
  String island,
  String activity, {
  bool settle = true,
}) async {
  await tester.ensureVisible(find.bySemanticsLabel(island));
  await tester.pumpAndSettle();
  await tester.tap(find.bySemanticsLabel(island));
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.bySemanticsLabel(activity));
  await tester.pumpAndSettle();
  await tester.tap(find.bySemanticsLabel(activity));
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
  }
}

void main() {
  late RecordingTonePlayer tones;

  setUp(() {
    tones = RecordingTonePlayer();
    createTonePlayer = () => tones;
    // Cached loads from an earlier test never finish in a new test's clock.
    rootBundle.clear();
  });

  testWidgets('music pad on Music Studio plays a note on every tap', (
    tester,
  ) async {
    final (_, voice, _) = await pumpApp(
      tester,
      children: const [('Yaakoub', AgeBand.littleExplorers)],
    );
    await open(tester, 'Music Studio', 'Make music');
    expect(find.byType(MusicPadScreen), findsOneWidget);
    expect(voice.said.last, 'Tap the bars and the drum to make music!');

    await tester.tap(find.bySemanticsLabel('Bar 1'));
    await tester.tap(find.bySemanticsLabel('Bar 8'));
    await tester.tap(find.bySemanticsLabel('Drum'));
    await tester.pumpAndSettle();
    expect(tones.played, ['marimba:C5', 'marimba:C6', 'drum:A2']);
  });

  testWidgets('make music: no reward sound follows the instruments', (
    tester,
  ) async {
    await pumpApp(
      tester,
      children: const [('Yaakoub', AgeBand.littleExplorers)],
    );
    await open(tester, 'Music Studio', 'Make music');
    final sounds =
        AppServices.of(tester.element(find.byType(MusicPadScreen))).sounds
            as RecordingSounds;
    sounds.played.clear();
    for (var i = 0; i < 8; i++) {
      await tester.tap(find.bySemanticsLabel('Drum'));
      await tester.pump(const Duration(seconds: 1));
    }
    expect(tones.played, hasLength(8));
    expect(sounds.played, isEmpty);
    await tester.pumpAndSettle();
  });

  testWidgets('make music: the drum is drawn and the pads fit a phone', (
    tester,
  ) async {
    await pumpApp(
      tester,
      children: const [('Yaakoub', AgeBand.littleExplorers)],
    );
    await open(tester, 'Music Studio', 'Make music');
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('pad-drum')),
        matching: find.byWidgetPredicate(
          (w) =>
              w is Image &&
              (w.image as AssetImage).assetName == padPictures['drum'],
        ),
      ),
      findsOneWidget,
    );
    tester.view.physicalSize = const Size(844, 390);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    for (final id in ['drum', 'bell', 'shaker']) {
      final pad = tester.getRect(find.byKey(ValueKey('pad-$id')));
      expect(pad.bottom, lessThanOrEqualTo(390), reason: '$id fits');
      expect(pad.height, greaterThanOrEqualTo(88));
    }
  });

  testWidgets('the xylophone keeps low notes on the left in Arabic', (
    tester,
  ) async {
    await pumpApp(tester, language: 'ar');
    await open(tester, 'استوديو الموسيقى', 'لنعزف الموسيقى');
    final first = tester.getCenter(find.bySemanticsLabel('العمود 1'));
    final last = tester.getCenter(find.bySemanticsLabel('العمود 8'));
    expect(first.dx, lessThan(last.dx));
    expect(
      tester.getSize(find.bySemanticsLabel('العمود 8')).width,
      greaterThanOrEqualTo(72),
    );
  });

  testWidgets('copy the tune: Yako plays, then the toddler copies it', (
    tester,
  ) async {
    final (_, voice, _) = await pumpApp(
      tester,
      children: const [('Yaakoub', AgeBand.littleExplorers)],
    );
    await open(tester, 'Music Studio', 'Copy the tune', settle: false);
    expect(find.byType(EchoScreen), findsOneWidget);
    expect(find.bySemanticsLabel('Bar 3'), findsOneWidget);
    expect(find.bySemanticsLabel('Bar 4'), findsNothing);

    // Taps while Yako plays only make sound.
    await tester.tap(find.bySemanticsLabel('Bar 1'));
    await tester.pump(const Duration(seconds: 4));
    expect(voice.said.last, 'Your turn!');
    final yakoNotes = tones.played.length - 1;
    expect(yakoNotes, 1, reason: 'toddler tunes start with one note');

    final note = tones.played.last.split(':').last;
    final bar = {'C5': 1, 'D5': 2, 'E5': 3}[note]!;
    await tester.tap(find.bySemanticsLabel('Bar $bar'));
    await tester.pump();
    expect(voice.said.last, 'Great job!');
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('drawing on Art Corner: colours speak, fingers draw', (
    tester,
  ) async {
    final (_, voice, _) = await pumpApp(tester);
    await open(tester, 'Art Corner', 'Draw');
    expect(find.byType(DrawingScreen), findsOneWidget);
    expect(voice.said.last, 'Pick a colour and draw with your finger!');

    await tester.tap(find.bySemanticsLabel('blue'));
    await tester.pump();
    expect(voice.said.last, 'blue');

    final paper = find.bySemanticsLabel('Drawing paper');
    final painter = find.descendant(
      of: paper,
      matching: find.byType(CustomPaint),
    );
    await tester.drag(paper, const Offset(200, 100));
    await tester.pump();
    var drawing =
        (tester.widget<CustomPaint>(painter).painter! as DrawingPainter)
            .drawing;
    expect(drawing.strokes.single.color, const Color(0xFF2F6FD0));

    await tester.tap(find.bySemanticsLabel('Clean the paper'));
    await tester.pump();
    expect(drawing.isEmpty, isTrue);
    await tester.tap(find.bySemanticsLabel('Undo'));
    await tester.pump();
    expect(drawing.strokes, hasLength(1));
  });

  testWidgets('animal sounds on Discovery Zoo asks who makes a sound', (
    tester,
  ) async {
    final (_, voice, _) = await pumpApp(tester, language: 'fr');
    await tester.ensureVisible(find.bySemanticsLabel('Le zoo des découvertes'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Le zoo des découvertes'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.bySemanticsLabel('Les cris des animaux'));
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Les cris des animaux'));
    // Balloons bob forever, so pump a fixed time instead of settling.
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(AnimalSoundsScreen), findsOneWidget);
    expect(voice.said.last, startsWith('Qui fait '));
  });

  testWidgets('find the colour asks where a colour is, in Arabic', (
    tester,
  ) async {
    final (_, voice, _) = await pumpApp(
      tester,
      language: 'ar',
      children: const [('Yaakoub', AgeBand.littleExplorers)],
    );
    await open(tester, 'ركن الرسم', 'ابحث عن اللون');
    expect(find.byType(ColorShapeScreen), findsOneWidget);
    expect(voice.said.last, startsWith('أين '));
    expect(
      find.descendant(
        of: find.byType(ColorShapeScreen),
        matching: find.byType(CustomPaint),
      ),
      findsAtLeastNWidgets(2),
    );
  });

  testWidgets('song box plays the song that is tapped', (tester) async {
    final (_, voice, _) = await pumpApp(
      tester,
      children: const [('Yaakoub', AgeBand.littleExplorers)],
    );
    await open(tester, 'Music Studio', 'Song box');
    expect(find.byType(SongBoxScreen), findsOneWidget);
    expect(
      voice.said.last,
      'Tap a picture to hear a song! Tap it again to stop.',
    );

    await tester.tap(find.byKey(const ValueKey('song_mary_had_a_lamb')));
    await tester.pumpAndSettle();
    expect(voice.said.last, 'Mary had a little lamb');
  });
}
