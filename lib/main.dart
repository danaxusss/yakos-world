import 'package:material_ui/material_ui.dart';

import 'app/app_services.dart';
import 'app/yakos_app.dart';
import 'audio/sounds.dart';
import 'audio/voice.dart';
import 'data/app_database.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = AppDatabase();
  final settings = await AppSettings.load(db);
  final sounds = DeviceSounds(
    effectsOn: await db.readSetting(Sounds.effectsKey) != 'false',
    musicOn: await db.readSetting(Sounds.musicKey) != 'false',
    save: db.writeSetting,
  );
  runApp(
    AppServices(
      db: db,
      voice: DeviceVoice(),
      settings: settings,
      sounds: sounds,
      child: YakosApp(settings: settings),
    ),
  );
}
