import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yakos_world/app/app_services.dart';
import 'package:yakos_world/app/yakos_app.dart';
import 'package:yakos_world/audio/voice.dart';
import 'package:yakos_world/characters/cast.dart';
import 'package:yakos_world/data/app_database.dart';
import 'package:yakos_world/parent/dashboard_screen.dart';
import 'package:yakos_world/screens/parent_area_screen.dart';

Future<void> pumpScreen(WidgetTester tester, Widget screen, String lang) async {
  final db = AppDatabase(NativeDatabase.memory());
  addTearDown(db.close);
  await db.addProfile(name: 'Yaakoub', ageBand: 'curiousMinds');
  final settings = AppSettings(
    db,
    locale: Locale(lang),
    profiles: await db.allProfiles(),
    heroes: {for (final p in await db.allProfiles()) p.id: GameCharacter.yako},
  );
  tester.view.physicalSize = const Size(1280, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    AppServices(
      db: db,
      voice: RecordingVoice(),
      settings: settings,
      child: YakosApp(settings: settings),
    ),
  );
  await tester.pumpAndSettle();
  tester
      .state<NavigatorState>(find.byType(Navigator))
      .push(MaterialPageRoute<void>(builder: (_) => screen));
  await tester.pumpAndSettle();
}

void main() {
  for (final lang in ['en', 'ar', 'fr']) {
    for (final (name, screen) in [
      ('parent area', const ParentAreaScreen()),
      ('dashboard', const DashboardScreen()),
    ]) {
      testWidgets('$name in $lang meets tap target and label guidelines', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await pumpScreen(tester, screen, lang);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        handle.dispose();
      });
    }
  }
}
