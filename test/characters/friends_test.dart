import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yakos_world/characters/friend_painters.dart';
import 'package:yakos_world/characters/friends.dart';
import 'package:yakos_world/l10n/generated/app_localizations.dart';
import 'package:yakos_world/world/world.dart';

Widget _app(Widget child, {Locale locale = const Locale('en')}) => MaterialApp(
  locale: locale,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: Center(child: child)),
);

void main() {
  test('every friend paints in every look without error', () {
    for (final friend in Friend.values) {
      for (final look in const [
        FriendLook.rest,
        FriendLook(blink: 1, smile: 1, wave: 1),
        FriendLook(blink: 0.5, smile: 0.5, wave: 0.5),
      ]) {
        final recorder = ui.PictureRecorder();
        FriendPainter(
          friend,
          look,
        ).paint(ui.Canvas(recorder), const Size(120, 120));
        recorder.endRecording().dispose();
      }
    }
  });

  test('every friend has a name and a hello in the ARB files', () {
    final arb = jsonDecode(
      File('lib/l10n/app_en.arb').readAsStringSync(),
    ) as Map<String, dynamic>;
    for (final friend in Friend.values) {
      expect(arb, contains(friend.nameKey));
      expect(arb, contains(friend.helloKey));
    }
  });

  test('every island has a friend and most friends have an island', () {
    final hosts = worldIslands.map((i) => i.friend).toSet();
    expect(hosts, containsAll(Friend.values));
  });

  testWidgets('a friend is named for screen readers and giggles when tapped', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(_app(FriendView(Friend.kiki, onTap: () => taps++)));
    expect(find.bySemanticsLabel('Kiki'), findsOneWidget);
    await tester.tap(find.byType(FriendView));
    await tester.pump(const Duration(milliseconds: 300));
    expect(taps, 1);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('friends are named in Arabic too', (tester) async {
    await tester.pumpWidget(
      _app(const FriendView(Friend.jamal), locale: const Locale('ar')),
    );
    expect(find.bySemanticsLabel('جمال'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a friend keeps still when motion is reduced', (tester) async {
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: _app(const FriendView(Friend.bip)),
      ),
    );
    // No animation is running, so nothing is left to pump.
    expect(tester.hasRunningAnimations, isFalse);
  });

  test('every friend has a picture for every pose', () {
    for (final friend in Friend.values) {
      for (final pose in FriendPose.values) {
        expect(
          File(friend.asset(pose)).existsSync(),
          isTrue,
          reason: friend.asset(pose),
        );
      }
    }
    for (var i = 0; i < talaColors.length; i++) {
      expect(File(talaColorAsset(i)).existsSync(), isTrue);
    }
    expect(talaColorNames, hasLength(talaColors.length));
  });

  test('motions pick matching poses', () {
    expect(poseFor(YakoMotion.wave), FriendPose.waving);
    expect(poseFor(YakoMotion.celebrate), FriendPose.cheering);
    expect(poseFor(YakoMotion.giggle), FriendPose.laughing);
    expect(poseFor(YakoMotion.idle), FriendPose.standing);
  });
}
