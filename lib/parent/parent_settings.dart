import 'package:flutter/foundation.dart';

import '../data/app_database.dart';
import '../profiles/age_band.dart';

/// Choices a parent makes in the parent area, stored on the device.
class ParentSettings extends ChangeNotifier {
  ParentSettings(
    this._db, {
    this._noorGarden = true,
    this._sound = true,
    this._highContrast = false,
    this._dailyLimitMinutes,
  });

  static const String noorGardenKey = 'parent.noorGarden';
  static const String soundKey = 'parent.sound';
  static const String highContrastKey = 'parent.highContrast';
  static const String dailyLimitKey = 'parent.dailyLimitMinutes';

  /// Daily limits a parent can pick, in minutes. 0 means no limit.
  static const List<int> limitChoices = [10, 20, 30, 45, 60, 0];

  final AppDatabase _db;
  bool _noorGarden;
  bool _sound;
  bool _highContrast;
  int? _dailyLimitMinutes;

  /// The Noor Garden island (Islamic content). On by default; a parent can
  /// turn it off.
  bool get noorGarden => _noorGarden;

  /// Yako's voice and sounds.
  bool get sound => _sound;

  /// Stronger colours and outlines for children who need them.
  bool get highContrast => _highContrast;

  /// The limit the parent picked, or null to follow the age band default.
  int? get dailyLimitChoice => _dailyLimitMinutes;

  /// Default from the plan: 20 minutes a day for ages 2–4, 30 for 4–8.
  static int defaultLimitFor(AgeBand band) => switch (band) {
    AgeBand.littleExplorers || AgeBand.curiousMinds => 20,
    AgeBand.youngLearners || AgeBand.brightStars => 30,
  };

  /// Minutes a child of [band] may play per day; null means no limit.
  Duration? dailyLimitFor(AgeBand band) {
    final minutes = _dailyLimitMinutes ?? defaultLimitFor(band);
    return minutes == 0 ? null : Duration(minutes: minutes);
  }

  static Future<ParentSettings> load(AppDatabase db) async {
    bool flag(String? v, bool fallback) => v == null ? fallback : v == 'true';
    return ParentSettings(
      db,
      noorGarden: flag(await db.readSetting(noorGardenKey), true),
      sound: flag(await db.readSetting(soundKey), true),
      highContrast: flag(await db.readSetting(highContrastKey), false),
      dailyLimitMinutes: int.tryParse(
        await db.readSetting(dailyLimitKey) ?? '',
      ),
    );
  }

  Future<void> setNoorGarden(bool value) async {
    _noorGarden = value;
    notifyListeners();
    await _db.writeSetting(noorGardenKey, '$value');
  }

  Future<void> setSound(bool value) async {
    _sound = value;
    notifyListeners();
    await _db.writeSetting(soundKey, '$value');
  }

  Future<void> setHighContrast(bool value) async {
    _highContrast = value;
    notifyListeners();
    await _db.writeSetting(highContrastKey, '$value');
  }

  /// [minutes] from [limitChoices], or null for the age band default.
  Future<void> setDailyLimit(int? minutes) async {
    _dailyLimitMinutes = minutes;
    notifyListeners();
    await _db.writeSetting(dailyLimitKey, minutes == null ? '' : '$minutes');
  }
}
