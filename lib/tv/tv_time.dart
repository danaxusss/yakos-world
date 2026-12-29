import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';

import '../app/app_services.dart';
import '../data/app_database.dart';

/// How long the active child has watched Yako TV today, against the limit
/// the parent set. Only time with a video really playing counts.
///
/// It also counts as play time, so the daily play limit still applies.
class TvTime extends ChangeNotifier {
  TvTime(this._db, this._settings) {
    _settings.addListener(notifyListeners);
  }

  /// How much is counted before it is written to the database.
  static const Duration saveEvery = Duration(seconds: 5);

  final AppDatabase _db;
  final AppSettings _settings;
  int? _profileId;
  String _day = '';
  int _seconds = 0;
  int _unsaved = 0;
  bool _disposed = false;

  Duration get watchedToday => Duration(seconds: _seconds);

  bool get isTimeUp {
    final limit = _settings.parent.tvLimitFor(_settings.ageBand);
    return limit != null && watchedToday >= limit;
  }

  Future<void> load() async {
    final profileId = _settings.activeProfile?.id;
    final day = AppDatabase.dayKey(clock.now());
    final row = profileId == null ? null : await _db.playDay(profileId, day);
    if (_disposed) return;
    _profileId = profileId;
    _day = day;
    _seconds = row?.tvSeconds ?? 0;
    notifyListeners();
  }

  /// Counts [time] of watching.
  Future<void> watched(Duration time) async {
    if (AppDatabase.dayKey(clock.now()) != _day) {
      // A new day has begun.
      await save();
      await load();
    }
    _seconds += time.inSeconds;
    _unsaved += time.inSeconds;
    if (!_disposed) notifyListeners();
    if (_unsaved >= saveEvery.inSeconds || isTimeUp) await save();
  }

  Future<void> save() async {
    final profileId = _profileId;
    final seconds = _unsaved;
    _unsaved = 0;
    if (profileId == null || seconds == 0) return;
    await _db.addTvSeconds(profileId, _day, seconds);
  }

  @override
  void dispose() {
    _disposed = true;
    _settings.removeListener(notifyListeners);
    super.dispose();
  }
}
