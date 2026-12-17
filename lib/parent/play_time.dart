import 'dart:async';

import 'package:flutter/widgets.dart';

import '../app/app_services.dart';
import '../data/app_database.dart';

/// Counts how long the active child plays each day, stores it on the device
/// and says when the parent's daily limit is reached.
///
/// Time counts only while the app is in the foreground, in steps of [tick].
class PlayTimeTracker extends ChangeNotifier {
  PlayTimeTracker(
    this._db,
    this._settings, {
    this.tick = const Duration(seconds: 10),
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now {
    _settings.addListener(_onSettings);
    _lifecycle = AppLifecycleListener(onStateChange: _onLifecycle);
    _timer = Timer.periodic(tick, (_) => unawaited(_onTick()));
    unawaited(_reload());
  }

  final AppDatabase _db;
  final AppSettings _settings;
  final Duration tick;
  final DateTime Function() _now;
  late final AppLifecycleListener _lifecycle;
  late final Timer _timer;

  bool _foreground = true;
  int? _profileId;
  String _day = '';
  int _seconds = 0;
  int _extraSeconds = 0;
  bool _disposed = false;

  /// Seconds the active child has played today.
  Duration get playedToday => Duration(seconds: _seconds);

  /// Today's limit for the active child including extra time, or null.
  Duration? get limitToday {
    final limit = _settings.parent.dailyLimitFor(_settings.ageBand);
    if (limit == null) return null;
    return limit + Duration(seconds: _extraSeconds);
  }

  bool get isTimeUp {
    final limit = limitToday;
    return _profileId != null && limit != null && playedToday >= limit;
  }

  void _onLifecycle(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
  }

  void _onSettings() {
    if (_settings.activeProfile?.id != _profileId) {
      unawaited(_reload());
    } else {
      // The limit may have changed.
      _notify();
    }
  }

  Future<void> _reload() async {
    final profileId = _settings.activeProfile?.id;
    final day = AppDatabase.dayKey(_now());
    final row = profileId == null ? null : await _db.playDay(profileId, day);
    if (_disposed) return;
    _profileId = profileId;
    _day = day;
    _seconds = row?.seconds ?? 0;
    _extraSeconds = row?.extraSeconds ?? 0;
    _notify();
  }

  Future<void> _onTick() async {
    if (AppDatabase.dayKey(_now()) != _day) await _reload();
    final profileId = _profileId;
    if (_disposed || !_foreground || profileId == null || isTimeUp) return;
    _seconds += tick.inSeconds;
    _notify();
    await _db.addPlaySeconds(profileId, _day, tick.inSeconds);
  }

  /// A parent gives the active child [extra] more time today.
  Future<void> grantExtra(Duration extra) async {
    final profileId = _profileId;
    if (profileId == null) return;
    _extraSeconds += extra.inSeconds;
    _notify();
    await _db.addExtraSeconds(profileId, _day, extra.inSeconds);
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _timer.cancel();
    _lifecycle.dispose();
    _settings.removeListener(_onSettings);
    super.dispose();
  }
}
