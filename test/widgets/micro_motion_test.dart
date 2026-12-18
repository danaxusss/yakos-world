import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yakos_world/app/transitions.dart';
import 'package:yakos_world/characters/friends.dart';
import 'package:yakos_world/l10n/generated/app_localizations.dart';
import 'package:yakos_world/rewards/celebration.dart';
import 'package:yakos_world/rewards/celebration_effects.dart';
import 'package:yakos_world/widgets/big_round_button.dart';
import 'package:yakos_world/widgets/micro_motion.dart';
import 'package:yakos_world/widgets/yako_image.dart';
import 'package:yakos_world/world/world.dart';

Widget _app(Widget child, {bool reduce = false, bool contrast = false}) =>
    MediaQuery(
      data: MediaQueryData(disableAnimations: reduce, highContrast: contrast),
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: Center(child: child)),
      ),
    );

double _scaleOf(WidgetTester tester) => tester
    .widget<ScaleTransition>(
      find.descendant(
        of: find.byType(Squishy),
        matching: find.byType(ScaleTransition),
      ),
    )
    .scale
    .value;

void _paint(CustomPainter painter) {
  final recorder = ui.PictureRecorder();
  painter.paint(ui.Canvas(recorder), const Size(800, 600));
  recorder.endRecording().dispose();
}

void main() {
  testWidgets('a button squishes while pressed and springs back', (
    tester,
  ) async {
    var pressed = 0;
    await tester.pumpWidget(
      _app(
        BigRoundButton(
          icon: Icons.home_rounded,
          label: 'Home',
          onPressed: () => pressed++,
        ),
      ),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(BigRoundButton)),
    );
    await tester.pump();
    await tester.pump(Squishy.pressTime);
    expect(_scaleOf(tester), lessThan(0.95));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(_scaleOf(tester), closeTo(1, 1e-6));
    expect(pressed, 1);
  });

  testWidgets('no squish when motion is reduced', (tester) async {
    await tester.pumpWidget(
      _app(
        BigRoundButton(
          icon: Icons.home_rounded,
          label: 'Home',
          onPressed: () {},
        ),
        reduce: true,
      ),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(BigRoundButton)),
    );
    await tester.pump(Squishy.pressTime);
    expect(_scaleOf(tester), 1);
    await gesture.up();
  });

  test('a staggered list arrives within 600 ms', () {
    for (final count in [1, 3, 8, 30]) {
      final last = PopIn.stagger(count - 1, count);
      expect(
        last + const Duration(milliseconds: 420),
        lessThanOrEqualTo(const Duration(milliseconds: 600)),
      );
    }
    expect(PopIn.stagger(2, 4), greaterThan(PopIn.stagger(1, 4)));
  });

  testWidgets('cards pop in and settle; at once with reduced motion', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(const PopIn(delay: Duration(milliseconds: 100), child: Text('A'))),
    );
    expect(find.byType(Opacity), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.byType(Opacity), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(_app(const PopIn(child: Text('A')), reduce: true));
    expect(find.byType(Opacity), findsNothing);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('a happy pose sparkles, then the sparkle is gone', (
    tester,
  ) async {
    Widget yako(YakoPose pose) => _app(YakoImage(pose, height: 120));
    await tester.pumpWidget(yako(YakoPose.curious));
    await tester.pumpAndSettle();
    bool sparkling() => find
        .descendant(
          of: find.byType(SparkleBurst),
          matching: find.byWidgetPredicate(
            (w) => w is CustomPaint && w.painter is SparklePainter,
          ),
        )
        .evaluate()
        .isNotEmpty;
    expect(sparkling(), isFalse);
    await tester.pumpWidget(yako(YakoPose.laughing));
    await tester.pump(const Duration(milliseconds: 200));
    expect(sparkling(), isTrue);
    await tester.pumpAndSettle();
    expect(sparkling(), isFalse);
    // A "try again" pose does not sparkle.
    await tester.pumpWidget(yako(YakoPose.thinking));
    await tester.pump(const Duration(milliseconds: 200));
    expect(sparkling(), isFalse);
    await tester.pumpWidget(const SizedBox());
  });

  test('every party effect paints, also in high contrast', () {
    for (final t in [0.0, 0.1, 0.3, 0.5, 0.8, 1.0]) {
      for (final contrast in [false, true]) {
        _paint(StarBurstPainter(t, seed: 4, highContrast: contrast));
        _paint(BalloonsPainter(t, seed: 4, highContrast: contrast));
        _paint(FireworksPainter(t, seed: 4, highContrast: contrast));
        _paint(SparklePainter(t, seed: 4, highContrast: contrast));
        _paint(ConfettiPainter(const [], t, highContrast: contrast));
      }
    }
  });

  for (final style in CelebrationStyle.values) {
    testWidgets('the ${style.name} celebration with each guest closes', (
      tester,
    ) async {
      for (final guest in CelebrationGuest.values) {
        var closed = 0;
        await tester.pumpWidget(
          _app(
            CelebrationOverlay(
              activity: memoryMatch,
              friend: Friend.kiki,
              isNew: true,
              stars: 2,
              style: style,
              guest: guest,
              onDone: () => closed++,
            ),
            contrast: guest.index.isEven,
          ),
        );
        expect(find.byType(FriendView), findsOneWidget);
        await tester.pump(CelebrationOverlay.guestEntry);
        await tester.pump(CelebrationOverlay.duration);
        await tester.pump();
        expect(closed, 1, reason: '${style.name} ${guest.name}');
        await tester.pumpWidget(const SizedBox());
      }
    });
  }

  testWidgets('an island opens with a reveal that settles', (tester) async {
    for (final reduce in [false, true]) {
      await tester.pumpWidget(
        _app(
          Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                IslandRoute<void>(
                  color: Colors.teal,
                  builder: (_) => const Text('island'),
                ),
              ),
              child: const Text('go'),
            ),
          ),
          reduce: reduce,
        ),
      );
      await tester.tap(find.text('go'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('island'), findsOneWidget, reason: 'reduce: $reduce');
      await tester.pump(IslandRoute.duration);
      await tester.pumpAndSettle();
      expect(tester.hasRunningAnimations, isFalse);
      await tester.pumpWidget(const SizedBox());
    }
  });
}
