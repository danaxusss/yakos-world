import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yakos_world/activities/noor/dua_pack.dart';
import 'package:yakos_world/activities/noor/dua_screen.dart';
import 'package:yakos_world/app/app_services.dart';
import 'package:yakos_world/audio/voice.dart';
import 'package:yakos_world/data/app_database.dart';
import 'package:yakos_world/l10n/generated/app_localizations.dart';
import 'package:yakos_world/profiles/age_band.dart';

DuaPack loadPack() => DuaPack.fromJson(
  jsonDecode(File(DuaPack.assetPath).readAsStringSync())
      as Map<String, dynamic>,
);

void main() {
  test("every du'a has tashkeel, a source, a scene and three languages", () {
    final pack = loadPack();
    expect(pack.reviewed, isFalse);
    final tashkeel = RegExp('[\u064B-\u0652]');
    for (final item in pack.items) {
      expect(item.arabic, contains(tashkeel), reason: item.id);
      expect(item.source, isNotEmpty);
      expect(duaScenes, contains(item.picture), reason: item.id);
      for (final lang in ['en', 'ar', 'fr']) {
        expect(item.scene[lang], isNotEmpty, reason: '${item.id} $lang');
      }
    }
  });

  test("a du'a without a source is rejected", () {
    expect(
      () => DuaItem.fromJson({
        'id': 'x',
        'arabic': 'بِسْمِ اللَّهِ',
        'scene': {'en': 'x'},
      }),
      throwsFormatException,
    );
  });

  testWidgets("tapping the right moment explains the du'a", (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final profile = await db.addProfile(
      name: 'Y',
      ageBand: AgeBand.youngLearners.name,
    );
    final voice = RecordingVoice();
    final pack = loadPack();
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      AppServices(
        db: db,
        voice: voice,
        settings: AppSettings(db, profiles: [profile]),
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: DuaScreen(pack: pack, random: Random(5)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(voice.said.single, contains('When do we say it'));

    final shown = tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data)
        .toSet();
    final target = pack.items.firstWhere((i) => shown.contains(i.arabic));
    await tester.tap(find.bySemanticsLabel(target.sceneText('en')));
    await tester.pumpAndSettle();
    expect(voice.said.last, target.sceneText('en'));
    expect(find.byIcon(Icons.arrow_forward_rounded), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_forward_rounded));
    await tester.pumpAndSettle();
    expect(voice.said.last, isNot(target.sceneText('en')));
  });
}
