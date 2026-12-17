import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:yakos_world/activities/music/music_pad_screen.dart';
import 'package:yakos_world/audio/tone_player.dart';
import 'package:yakos_world/profiles/age_band.dart';

import 'app_test.dart' show pumpApp;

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
    await tester.tap(find.bySemanticsLabel('Music Studio'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Make music'));
    await tester.pumpAndSettle();
    expect(find.byType(MusicPadScreen), findsOneWidget);
    expect(voice.said.last, 'Tap the bars and the drum to make music!');

    await tester.tap(find.bySemanticsLabel('Bar 1'));
    await tester.tap(find.bySemanticsLabel('Bar 8'));
    await tester.tap(find.bySemanticsLabel('Drum'));
    await tester.pumpAndSettle();
    expect(tones.played, ['marimba:C5', 'marimba:C6', 'drum:A2']);
  });

  testWidgets('the xylophone keeps low notes on the left in Arabic', (
    tester,
  ) async {
    await pumpApp(tester, language: 'ar');
    await tester.tap(find.bySemanticsLabel('استوديو الموسيقى'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('لنعزف الموسيقى'));
    await tester.pumpAndSettle();
    final first = tester.getCenter(find.bySemanticsLabel('العمود 1'));
    final last = tester.getCenter(find.bySemanticsLabel('العمود 8'));
    expect(first.dx, lessThan(last.dx));
    expect(
      tester.getSize(find.bySemanticsLabel('العمود 8')).width,
      greaterThanOrEqualTo(72),
    );
  });
}
