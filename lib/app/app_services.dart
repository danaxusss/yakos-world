import 'package:flutter/widgets.dart';

import '../audio/voice.dart';
import '../data/app_database.dart';

/// The languages the app ships with, in order of priority.
const List<Locale> supportedAppLocales = [
  Locale('en'),
  Locale('ar'),
  Locale('fr'),
];

/// App-wide settings that the UI listens to.
class AppSettings extends ChangeNotifier {
  AppSettings(this._db, {this._locale = const Locale('en')});

  static const String localeKey = 'locale';

  final AppDatabase _db;
  Locale _locale;

  Locale get locale => _locale;

  static Future<AppSettings> load(AppDatabase db) async {
    final code = await db.readSetting(localeKey);
    final match = supportedAppLocales.where((l) => l.languageCode == code);
    return AppSettings(
      db,
      locale: match.isEmpty ? supportedAppLocales.first : match.first,
    );
  }

  Future<void> setLocale(Locale locale) async {
    if (locale == _locale) return;
    _locale = locale;
    notifyListeners();
    await _db.writeSetting(localeKey, locale.languageCode);
  }
}

/// Gives every screen access to the database, voice and settings.
class AppServices extends InheritedWidget {
  const AppServices({
    super.key,
    required this.db,
    required this.voice,
    required this.settings,
    required super.child,
  });

  final AppDatabase db;
  final Voice voice;
  final AppSettings settings;

  static AppServices of(BuildContext context) {
    final services = context.dependOnInheritedWidgetOfExactType<AppServices>();
    assert(services != null, 'No AppServices above this context.');
    return services!;
  }

  @override
  bool updateShouldNotify(AppServices oldWidget) =>
      db != oldWidget.db ||
      voice != oldWidget.voice ||
      settings != oldWidget.settings;
}
