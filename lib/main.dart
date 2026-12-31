import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app_services.dart';
import 'app/yakos_app.dart';
import 'audio/cast_voice.dart';
import 'audio/settings_voice.dart';
import 'audio/sounds.dart';
import 'audio/voice.dart';
import 'data/app_database.dart';
import 'parent/kid_lock.dart';
import 'tv/desktop_video.dart';
import 'tv/tv_library.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await _phonesLieOnTheirSide();
  startDesktopVideo();
  final db = AppDatabase();
  final settings = await AppSettings.load(db);
  final sounds = DeviceSounds(
    effectsOn: await db.readSetting(Sounds.effectsKey) != 'false',
    musicOn: await db.readSetting(Sounds.musicKey) != 'false',
    save: db.writeSetting,
  );
  // The parent's main sound switch silences effects and music too.
  void followParent() => sounds.allowed = settings.parent.sound;
  followParent();
  settings.parent.addListener(followParent);
  // Kid lock on computers. Debug runs stay unlocked so developers can work.
  void followKidLock() =>
      KidLock.instance.setLocked(settings.parent.kidLock && !kDebugMode);
  followKidLock();
  settings.parent.addListener(followKidLock);
  runApp(
    AppServices(
      db: db,
      voice: CastVoice(SettingsVoice(DeviceVoice(), settings.parent), settings),
      settings: settings,
      sounds: sounds,
      tv: await TvLibrary.load(db),
      child: YakosApp(settings: settings, intro: true),
    ),
  );
}

/// The games are laid out wide, so a phone always shows them on its side.
/// Tablets have room both ways and turn freely.
Future<void> _phonesLieOnTheirSide() async {
  final phone =
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);
  if (!phone) return;
  final view = PlatformDispatcher.instance.views.firstOrNull;
  if (view == null || view.devicePixelRatio == 0) return;
  final shortSide =
      view.display.size.shortestSide / view.display.devicePixelRatio;
  if (shortSide >= 600) return;
  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
}
