import 'package:flutter/foundation.dart';

import '../data/app_database.dart';
import '../profiles/age_band.dart';
import '../widgets/big_pointer.dart';

/// Choices a parent makes in the parent area, stored on the device.
class ParentSettings extends ChangeNotifier {
  ParentSettings(
    this._db, {
    this._noorGarden = true,
    this._sound = true,
    this._highContrast = false,
    this._allGames = false,
    this._kidLock = true,
    this._pointerSize = PointerSize.normal,
    this._dailyLimitMinutes,
    this._tv = true,
    this._tvLimitMinutes,
  });

  static const String noorGardenKey = 'parent.noorGarden';
  static const String soundKey = 'parent.sound';
  static const String highContrastKey = 'parent.highContrast';
  static const String allGamesKey = 'parent.allGames';
  static const String kidLockKey = 'parent.kidLock';
  static const String pointerSizeKey = 'parent.pointerSize';
  static const String dailyLimitKey = 'parent.dailyLimitMinutes';

  static const String tvKey = 'parent.tv';
  static const String tvLimitKey = 'parent.tvLimitMinutes';

  /// Yako TV limits a parent can pick, in minutes a day. 0 means no limit.
  static const List<int> tvLimitChoices = [5, 10, 15, 20, 30, 45, 60, 0];

  /// Daily limits a parent can pick, in minutes. 0 means no limit.
  static const List<int> limitChoices = [10, 20, 30, 45, 60, 0];

  final AppDatabase _db;
  bool _noorGarden;
  bool _sound;
  bool _highContrast;
  bool _allGames;
  bool _kidLock;
  PointerSize _pointerSize;
  int? _dailyLimitMinutes;
  bool _tv;
  int? _tvLimitMinutes;

  /// The Noor Garden island (Islamic content). On by default; a parent can
  /// turn it off.
  bool get noorGarden => _noorGarden;

  /// Yako's voice and sounds.
  bool get sound => _sound;

  /// Stronger colours and outlines for children who need them.
  bool get highContrast => _highContrast;

  /// Show every game on each island, not only the ones that suit the
  /// child's age band. Off by default.
  bool get allGames => _allGames;

  /// On a computer: keep the app fullscreen and block the keys that switch
  /// to other apps. On by default.
  bool get kidLock => _kidLock;

  /// How big the mouse pointer is on a computer.
  PointerSize get pointerSize => _pointerSize;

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

  /// Whether the child sees Yako TV. On by default.
  bool get tv => _tv;

  /// The TV limit the parent picked, or null to follow the age band default.
  int? get tvLimitChoice => _tvLimitMinutes;

  /// Half the default play time: 10 minutes a day for ages 2–4, 15 for 4–8.
  static int defaultTvLimitFor(AgeBand band) => defaultLimitFor(band) ~/ 2;

  /// How long a child of [band] may watch per day; null means no limit.
  Duration? tvLimitFor(AgeBand band) {
    final minutes = _tvLimitMinutes ?? defaultTvLimitFor(band);
    return minutes == 0 ? null : Duration(minutes: minutes);
  }

  static Future<ParentSettings> load(AppDatabase db) async {
    bool flag(String? v, bool fallback) => v == null ? fallback : v == 'true';
    return ParentSettings(
      db,
      noorGarden: flag(await db.readSetting(noorGardenKey), true),
      sound: flag(await db.readSetting(soundKey), true),
      highContrast: flag(await db.readSetting(highContrastKey), false),
      allGames: flag(await db.readSetting(allGamesKey), false),
      kidLock: flag(await db.readSetting(kidLockKey), true),
      pointerSize: PointerSize.parse(await db.readSetting(pointerSizeKey)),
      dailyLimitMinutes: int.tryParse(
        await db.readSetting(dailyLimitKey) ?? '',
      ),
      tv: flag(await db.readSetting(tvKey), true),
      tvLimitMinutes: int.tryParse(await db.readSetting(tvLimitKey) ?? ''),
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

  Future<void> setAllGames(bool value) async {
    _allGames = value;
    notifyListeners();
    await _db.writeSetting(allGamesKey, '$value');
  }

  Future<void> setKidLock(bool value) async {
    _kidLock = value;
    notifyListeners();
    await _db.writeSetting(kidLockKey, '$value');
  }

  Future<void> setTv(bool value) async {
    _tv = value;
    notifyListeners();
    await _db.writeSetting(tvKey, '$value');
  }

  /// [minutes] from [tvLimitChoices], or null for the age band default.
  Future<void> setTvLimit(int? minutes) async {
    _tvLimitMinutes = minutes;
    notifyListeners();
    await _db.writeSetting(tvLimitKey, minutes == null ? '' : '$minutes');
  }

  Future<void> setPointerSize(PointerSize value) async {
    _pointerSize = value;
    notifyListeners();
    await _db.writeSetting(pointerSizeKey, value.name);
  }

  /// [minutes] from [limitChoices], or null for the age band default.
  Future<void> setDailyLimit(int? minutes) async {
    _dailyLimitMinutes = minutes;
    notifyListeners();
    await _db.writeSetting(dailyLimitKey, minutes == null ? '' : '$minutes');
  }
}
