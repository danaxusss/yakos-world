// Opens any screen straight from the address bar, for visual checks:
//   flutter build web -t tool/qa/main_qa.dart
//   /?lang=ar&band=littleExplorers&open=memory      (a game)
//   &hero=fati plays as Fati; open=hero is the character picker
//   /?open=island:zoo | map | stickers | parent | welcome | tv | sleep
// Never part of a release build. `window.qaTargets()` lists what can be
// touched and `qaSaid` in the console logs every line Yako says.
import 'dart:convert';
import 'dart:js_interop';

import 'package:material_ui/material_ui.dart';
import 'package:yakos_world/app/app_services.dart';
import 'package:yakos_world/app/theme.dart';
import 'package:yakos_world/audio/cast_voice.dart';
import 'package:yakos_world/audio/sounds.dart';
import 'package:yakos_world/audio/voice.dart';
import 'package:yakos_world/characters/cast.dart';
import 'package:yakos_world/characters/cast_scope.dart';
import 'package:yakos_world/characters/cast_text.dart';
import 'package:yakos_world/data/app_database.dart';
import 'package:yakos_world/l10n/generated/app_localizations.dart';
import 'package:yakos_world/profiles/age_band.dart';
import 'package:yakos_world/rewards/activity_scope.dart';
import 'package:yakos_world/rewards/sticker_book_screen.dart';
import 'package:yakos_world/screens/hero_picker_screen.dart';
import 'package:yakos_world/screens/home_screen.dart';
import 'package:yakos_world/screens/parent_area_screen.dart';
import 'package:yakos_world/screens/welcome_screen.dart';
import 'package:yakos_world/tv/tv_library.dart';
import 'package:yakos_world/tv/tv_settings_screen.dart';
import 'package:yakos_world/tv/tv_shelf_screen.dart';
import 'package:yakos_world/widgets/ui_scale.dart';
import 'package:yakos_world/world/island_screen.dart';
import 'package:yakos_world/world/world.dart';

@JS('qaTargets')
external set _qaTargets(JSFunction f);

class _LogVoice extends RecordingVoice {
  @override
  Future<void> say(Utterance u, {required String language}) async {
    debugPrint('qaSaid ${jsonEncode({'text': u.text, 'clips': u.clips})}');
    await super.say(u, language: language);
  }
}

String _targets() {
  final out = <Map<String, Object?>>[];
  void visit(Element e) {
    final w = e.widget;
    String? kind;
    if (w is InkResponse && w.onTap != null) kind = 'ink';
    if (w is GestureDetector && (w.onTap != null || w.onTapDown != null)) {
      kind = 'tap';
    }
    if (w is GestureDetector &&
        (w.onPanUpdate != null || w.onPanStart != null)) {
      kind = 'pan';
    }
    if (w is Draggable) kind = 'drag';
    if (w is DragTarget) kind = 'target';
    if (w is Listener && w.onPointerDown != null && w.onPointerMove != null) {
      kind = 'pointer';
    }
    final box = e.renderObject;
    if (kind != null && box is RenderBox && box.hasSize && box.attached) {
      final r = MatrixUtils.transformRect(
        box.getTransformTo(null),
        Offset.zero & box.size,
      );
      out.add({
        'kind': kind,
        'x': r.center.dx.round(),
        'y': r.center.dy.round(),
        'w': r.width.round(),
        'h': r.height.round(),
      });
    }
    e.visitChildren(visit);
  }

  WidgetsBinding.instance.rootElement?.visitChildren(visit);
  return jsonEncode(out);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final q = Uri.base.queryParameters;
  final db = AppDatabase();
  final settings = await AppSettings.load(db);
  await settings.setLocale(Locale(q['lang'] ?? 'en'));
  final open = q['open'] ?? 'map';
  if (open != 'welcome' && settings.profiles.isEmpty) {
    await settings.addProfile(
      name: 'Yako',
      ageBand: AgeBand.fromName(q['band'] ?? 'curiousMinds'),
    );
  }
  await settings.chooseHero(
    GameCharacter.byName(q['hero']) ?? GameCharacter.yako,
  );
  _qaTargets = (() => _targets().toJS).toJS;
  Widget screen = switch (open) {
    'map' => const HomeScreen(),
    'stickers' => const StickerBookScreen(),
    'parent' => const ParentAreaScreen(),
    'welcome' => const WelcomeScreen(),
    'hero' => const HeroPickerScreen(),
    'tv' => const TvShelfScreen(),
    'tvsettings' => const TvSettingsScreen(),
    _ => const SizedBox(),
  };
  for (final island in worldIslands) {
    if (open == 'island:${island.id}') screen = IslandScreen(island: island);
    for (final a in island.activities) {
      if (a.id == open) {
        screen = ActivityScope(
          activityId: a.id,
          friend: island.friend,
          child: ActivityCast(
            activityId: a.id,
            noor: island.id == 'noor',
            child: Builder(builder: a.builder),
          ),
        );
      }
    }
  }
  final locale = settings.locale;
  runApp(
    AppServices(
      db: db,
      voice: CastVoice(_LogVoice(), settings),
      settings: settings,
      sounds: RecordingSounds(),
      tv: await TvLibrary.load(db),
      child: CastScope(
        cast: settings.cast,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          locale: locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: CastTextDelegate.all(settings.cast),
          theme: yakoTheme(locale),
          builder: (_, child) =>
              q['scale'] == 'off' ? child! : UiScale(child: child!),
          home: screen,
        ),
      ),
    ),
  );
}
