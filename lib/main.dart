import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player_media_kit/video_player_media_kit.dart';

import 'app/app_services.dart';
import 'app/yakos_app.dart';
import 'audio/settings_voice.dart';
import 'audio/sounds.dart';
import 'audio/voice.dart';
import 'data/app_database.dart';
import 'parent/kid_lock.dart';
import 'tv/tv_library.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  _startVideoPlayer();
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
      voice: SettingsVoice(DeviceVoice(), settings.parent),
      settings: settings,
      sounds: sounds,
      tv: await TvLibrary.load(db),
      child: YakosApp(settings: settings),
    ),
  );
}

/// Android, iOS, macOS and the web play video themselves; Windows and Linux
/// use the bundled libmpv.
void _startVideoPlayer() {
  try {
    VideoPlayerMediaKit.ensureInitialized(windows: true, linux: true);
  } catch (e) {
    // Only Yako TV needs it: the rest of the app works without.
    debugPrint('No video player: $e');
  }
}
