import 'dart:io';
import 'dart:math';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yakos_world/app/app_services.dart';
import 'package:yakos_world/audio/sfx_limiter.dart';
import 'package:yakos_world/audio/sounds.dart';
import 'package:yakos_world/audio/voice.dart';
import 'package:yakos_world/characters/cousin_life.dart';
import 'package:yakos_world/characters/cousin_view.dart';
import 'package:yakos_world/characters/cousins.dart' show cousinPoses;
import 'package:yakos_world/data/app_database.dart';
import 'package:yakos_world/l10n/generated/app_localizations.dart';
import 'package:yakos_world/world/map_life.dart';
import 'package:yakos_world/world/world_map.dart';

import '../widgets/app_test.dart' show pumpApp;

Future<RecordingSounds> _pump(
  WidgetTester tester,
  Widget child, {
  Locale locale = const Locale('en'),
  bool reduce = false,
}) async {
  final db = AppDatabase(NativeDatabase.memory());
  addTearDown(db.close);
  final sounds = RecordingSounds();
  await tester.pumpWidget(
    AppServices(
      db: db,
      voice: RecordingVoice(),
      settings: AppSettings(db),
      sounds: sounds,
      child: MediaQuery(
        data: MediaQueryData(disableAnimations: reduce),
        child: MaterialApp(
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: Center(child: child)),
        ),
      ),
    ),
  );
  return sounds;
}

String _shownPicture(WidgetTester tester) {
  final image = tester.widget<Image>(
    find.descendant(of: find.byType(CousinView), matching: find.byType(Image)),
  );
  return (image.image as AssetImage).assetName;
}

void main() {
  group('cousinFrame', () {
    for (final motion in CousinMotion.values) {
      test('${motion.name} starts and ends at rest', () {
        for (final t in [0.0, 1.0]) {
          final f = cousinFrame(motion, t);
          expect(f.lift, closeTo(0, 1e-9));
          expect(f.turn, closeTo(0, 1e-9));
          expect(f.scaleX, closeTo(1, 1e-9));
          expect(f.scaleY, closeTo(1, 1e-9));
        }
      });

      test('${motion.name} keeps the cousin on screen', () {
        for (var i = 0; i <= 100; i++) {
          final f = cousinFrame(motion, i / 100);
          expect(f.lift, inInclusiveRange(0, 0.25));
          expect(f.turn.abs(), lessThan(0.1));
          expect(f.scaleX, inInclusiveRange(0.85, 1.15));
          expect(f.scaleY, inInclusiveRange(0.85, 1.15));
        }
      });
    }

    test('jump squashes, then flies high', () {
      expect(cousinFrame(CousinMotion.jump, 0.09).scaleY, lessThan(0.92));
      expect(cousinFrame(CousinMotion.jump, 0.5).lift, greaterThan(0.2));
      expect(cousinFrame(CousinMotion.idle, 0.5).lift, lessThan(0.05));
    });
  });

  test('every motion has a picture for every cousin', () {
    for (final cousin in Cousin.values) {
      for (final motion in CousinMotion.values) {
        for (final framing in CousinFraming.values) {
          final path = cousin.asset(motion.picture(framing));
          expect(File(path).existsSync(), isTrue, reason: path);
        }
      }
    }
  });

  test('every cousin can show every shared picture', () {
    for (final cousin in Cousin.values) {
      for (final picture in [...cousinPoses, ...cousin.valuesPictures]) {
        final path = cousin.asset(picture);
        expect(File(path).existsSync(), isTrue, reason: path);
      }
    }
  });

  testWidgets('baby Lyna is smaller but as easy to tap', (tester) async {
    await _pump(tester, const CousinView(Cousin.lyna, height: 100));
    expect(find.bySemanticsLabel('Lyna'), findsOneWidget);
    expect(tester.getSize(find.byType(CousinView)).height, 100);
    expect(tester.getSize(find.byType(Image)).height, closeTo(80, 0.01));
    await tester.pumpWidget(const SizedBox());
  });

  test('tap reactions are happy, and only think and sad are held', () {
    expect(CousinMotion.tapReactions, isNot(contains(CousinMotion.sad)));
    expect(
      CousinMotion.values.where((m) => m.held),
      unorderedEquals([CousinMotion.think, CousinMotion.sad]),
    );
  });

  testWidgets('a cousin is named, reacts to a tap and settles', (tester) async {
    var taps = 0;
    final sounds = await _pump(
      tester,
      CousinView(Cousin.jawhar, onTap: () => taps++, random: Random(1)),
    );
    expect(find.bySemanticsLabel('Jawhar'), findsOneWidget);
    // Waves hello first.
    expect(_shownPicture(tester), endsWith('jawhar/pose_waving.png'));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(CousinView));
    expect(taps, 1);
    expect(sounds.played, hasLength(1));
    await tester.pump();
    final reaction = _shownPicture(tester);
    expect(
      CousinMotion.tapReactions.map((m) => 'jawhar/${m.body}.png'),
      contains(reaction.substring(reaction.indexOf('jawhar/'))),
    );
    await tester.pumpAndSettle();
    expect(tester.hasRunningAnimations, isFalse);
    // Back to rest after a pause.
    await tester.pump(CousinView.restPause);
    expect(_shownPicture(tester), endsWith('turnaround_front.png'));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('cousins are named in Arabic', (tester) async {
    await _pump(
      tester,
      const CousinView(Cousin.jasmine),
      locale: const Locale('ar'),
    );
    expect(find.bySemanticsLabel('يَاسْمِين'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a controller fires motions like triggers; held ones stay', (
    tester,
  ) async {
    final controller = CousinController();
    addTearDown(controller.dispose);
    await _pump(
      tester,
      CousinView(
        Cousin.fati,
        controller: controller,
        motion: CousinMotion.think,
        framing: CousinFraming.face,
        ambient: false,
      ),
    );
    expect(_shownPicture(tester), endsWith('fati/expression_thinking.png'));
    controller.fire(CousinMotion.jump);
    await tester.pump();
    expect(_shownPicture(tester), endsWith('fati/expression_laughing.png'));
    await tester.pumpAndSettle();
    await tester.pump(CousinView.restPause);
    // Thinking is held, so Fati goes back to it.
    expect(_shownPicture(tester), endsWith('fati/expression_thinking.png'));
    await tester.pumpAndSettle();
    expect(tester.hasRunningAnimations, isFalse);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('with reduced motion a tap still swaps the picture', (
    tester,
  ) async {
    final sounds = await _pump(
      tester,
      const CousinView(Cousin.fati),
      reduce: true,
    );
    expect(tester.hasRunningAnimations, isFalse);
    await tester.pump(CousinView.restPause);
    expect(_shownPicture(tester), endsWith('turnaround_front.png'));
    await tester.tap(find.byType(CousinView));
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
    expect(sounds.played, hasLength(1));
    expect(_shownPicture(tester), isNot(endsWith('turnaround_front.png')));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('wandering and peeking cousins settle when ambient is off', (
    tester,
  ) async {
    final sounds = await _pump(
      tester,
      const Row(
        mainAxisSize: MainAxisSize.min,
        children: [WanderingCousin(Cousin.jasmine), PeekingCousins()],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(CousinView), findsNWidgets(2));
    await tester.tap(find.byType(CousinView).first);
    // Reactions are random: two giggles in the same moment count as one tap.
    await tester.pump(SfxLimiter.sameMoment);
    await tester.tap(find.byType(CousinView).last);
    expect(sounds.played, hasLength(2));
    await tester.pumpAndSettle();
    expect(tester.hasRunningAnimations, isFalse);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('with ambient on, a cousin strolls along the beach', (
    tester,
  ) async {
    MapLife.ambient = true;
    addTearDown(() => MapLife.ambient = false);
    await _pump(
      tester,
      WanderingCousin(Cousin.jawhar, range: 60, random: Random(3)),
    );
    double x() => tester.getTopLeft(find.byType(CousinView)).dx;
    final start = x();
    // The first stroll starts within nine seconds and takes 1.2 s.
    await tester.pump(const Duration(seconds: 9));
    await tester.pump(const Duration(milliseconds: 1300));
    expect(x(), isNot(closeTo(start, 1)));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('with ambient on, the cousins take turns peeking', (
    tester,
  ) async {
    MapLife.ambient = true;
    addTearDown(() => MapLife.ambient = false);
    await _pump(tester, const PeekingCousins());
    expect(find.bySemanticsLabel('Fati'), findsOneWidget);
    await tester.pump(PeekingCousins.stay);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(PeekingCousins.away);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.bySemanticsLabel('Jasmine'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  for (final language in ['en', 'ar']) {
    testWidgets('cousins live on the home screen and the map ($language)', (
      tester,
    ) async {
      await pumpApp(tester, language: language);
      expect(find.byType(PeekingCousins), findsOneWidget);
      final map = find.byType(WorldMap);
      expect(
        find.descendant(of: map, matching: find.byType(WanderingCousin)),
        findsWidgets,
      );
      final context = tester.element(find.byType(PeekingCousins));
      final sounds = AppServices.of(context).sounds as RecordingSounds;
      final before = sounds.played.length;
      await tester.tap(
        find.descendant(
          of: find.byType(PeekingCousins),
          matching: find.byType(CousinView),
        ),
      );
      expect(sounds.played.length, before + 1);
      await tester.pumpAndSettle();
      expect(tester.hasRunningAnimations, isFalse);
    });
  }
}
