import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yakos_world/app/app_services.dart';
import 'package:yakos_world/app/theme.dart';
import 'package:yakos_world/audio/tone_player.dart';
import 'package:yakos_world/audio/voice.dart';
import 'package:yakos_world/data/app_database.dart';
import 'package:yakos_world/l10n/generated/app_localizations.dart';
import 'package:yakos_world/profiles/age_band.dart';
import 'package:yakos_world/rewards/activity_scope.dart';
import 'package:yakos_world/rewards/sticker_book_screen.dart';
import 'package:yakos_world/screens/hero_picker_screen.dart';
import 'package:yakos_world/screens/home_screen.dart';
import 'package:yakos_world/screens/parent_area_screen.dart';
import 'package:yakos_world/screens/welcome_screen.dart';
import 'package:yakos_world/tv/tv_settings_screen.dart';
import 'package:yakos_world/tv/tv_shelf_screen.dart';
import 'package:yakos_world/widgets/ui_scale.dart';
import 'package:yakos_world/world/island_screen.dart';
import 'package:yakos_world/world/world.dart';

/// Opens every screen and every game at the sizes children really use, in
/// English and Arabic, and fails if anything overflows or throws.
const Map<String, Size> _sizes = {
  'phone': Size(740, 360),
  'tablet upright': Size(768, 1024),
  'tablet': Size(1024, 768),
  'laptop': Size(1366, 768),
  'monitor': Size(1920, 1080),
};

void checkEveryScreen(String lang) {
  setUp(() {
    rootBundle.clear();
    createTonePlayer = RecordingTonePlayer.new;
  });

  Future<void> check(
    WidgetTester tester,
    Widget screen,
    String lang,
    AgeBand band,
  ) async {
    final problems = <String>[];
    final old = FlutterError.onError;
    for (final MapEntry(key: name, value: size) in _sizes.entries) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      final db = AppDatabase(NativeDatabase.memory());
      final settings = AppSettings(db, locale: Locale(lang));
      await tester.runAsync(
        () => settings.addProfile(name: 'Yako', ageBand: band),
      );
      FlutterError.onError = (d) =>
          problems.add('$name $lang ${band.name}: ${d.exceptionAsString()}');
      await tester.pumpWidget(
        AppServices(
          key: UniqueKey(),
          db: db,
          voice: RecordingVoice(),
          settings: settings,
          child: MaterialApp(
            locale: Locale(lang),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            theme: yakoTheme(Locale(lang)),
            builder: (_, child) => UiScale(child: child!),
            home: screen,
          ),
        ),
      );
      for (var i = 0; i < 6; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 15)),
        );
        await tester.pump(const Duration(milliseconds: 500));
      }
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 12));
      FlutterError.onError = old;
      await tester.runAsync(db.close);
    }
    tester.view.reset();
    expect(problems.toSet().join('\n'), isEmpty);
  }

  final screens = <String, Widget Function()>{
    'map': HomeScreen.new,
    'character picker': HeroPickerScreen.new,
    'sticker book': StickerBookScreen.new,
    'parent area': ParentAreaScreen.new,
    'welcome': WelcomeScreen.new,
    'Yako TV': TvShelfScreen.new,
    'Yako TV settings': TvSettingsScreen.new,
    for (final i in worldIslands)
      'island ${i.id}': () => IslandScreen(island: i),
  };
  for (final MapEntry(:key, :value) in screens.entries) {
    testWidgets('$key fits, $lang', (tester) async {
      await check(tester, value(), lang, AgeBand.curiousMinds);
    });
  }
  for (final island in worldIslands) {
    for (final a in island.activities.where((a) => a.isFor(lang))) {
      testWidgets('${a.id} fits, $lang', (tester) async {
        for (final band in {a.minBand, a.maxBand}) {
          await check(
            tester,
            ActivityScope(
              activityId: a.id,
              friend: island.friend,
              child: Builder(builder: a.builder),
            ),
            lang,
            band,
          );
        }
      });
    }
  }
}
