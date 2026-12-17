import 'package:material_ui/material_ui.dart';

import 'app/app_services.dart';
import 'app/yakos_app.dart';
import 'audio/settings_voice.dart';
import 'audio/voice.dart';
import 'data/app_database.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = AppDatabase();
  final settings = await AppSettings.load(db);
  runApp(
    AppServices(
      db: db,
      voice: SettingsVoice(DeviceVoice(), settings.parent),
      settings: settings,
      child: YakosApp(settings: settings),
    ),
  );
}
