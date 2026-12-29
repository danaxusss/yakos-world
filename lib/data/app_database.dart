import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../learning/mastery.dart';

part 'app_database.g.dart';

/// Simple key/value settings (language, difficulty levels, ...).
class SettingEntries extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

/// A child who plays on this device. Only a first name or nickname, an age
/// band and an avatar: nothing else about the child is stored.
class Profiles extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 30)();
  TextColumn get ageBand => text()();
  IntColumn get avatar => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// One answered round: which skill, whether the first tap was right, and
/// which play session it belonged to. Stays on the device.
class Attempts extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get profileId => integer().nullable().references(Profiles, #id)();
  TextColumn get skillId => text()();
  TextColumn get sessionId => text()();
  BoolColumn get correct => boolean()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// Play time per child per day, for the daily limit and the parent
/// dashboard. [day] is the local date as `yyyy-mm-dd`.
class PlayDays extends Table {
  IntColumn get profileId =>
      integer().references(Profiles, #id, onDelete: KeyAction.cascade)();
  TextColumn get day => text()();
  IntColumn get seconds => integer().withDefault(const Constant(0))();

  /// Extra time a parent granted that day, on top of the daily limit.
  IntColumn get extraSeconds => integer().withDefault(const Constant(0))();

  /// Time spent watching Yako TV, part of [seconds].
  IntColumn get tvSeconds => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => {profileId, day};
}

/// The app's local SQLite database. Everything is written here first; any
/// future cloud sync is opt-in by a parent and reads from this database.
@DriftDatabase(tables: [SettingEntries, Profiles, Attempts, PlayDays])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(
        executor ??
            driftDatabase(
              name: 'yakos_world',
              web: DriftWebOptions(
                sqlite3Wasm: Uri.parse('sqlite3.wasm'),
                driftWorker: Uri.parse('drift_worker.js'),
              ),
            ),
      );

  @override
  int get schemaVersion => 4;

  /// Most profiles per device, from the plan.
  static const int maxProfiles = 6;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.createTable(profiles);
        await m.addColumn(attempts, attempts.profileId);
      }
      if (from < 3) {
        await m.createTable(playDays);
      } else if (from < 4) {
        await m.addColumn(playDays, playDays.tvSeconds);
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  Future<List<Profile>> allProfiles() =>
      (select(profiles)..orderBy([(t) => OrderingTerm.asc(t.id)])).get();

  Future<Profile> addProfile({
    required String name,
    required String ageBand,
    int avatar = 0,
  }) async {
    final count = await profiles.count().getSingle();
    if (count >= maxProfiles) {
      throw StateError('At most $maxProfiles profiles per device.');
    }
    return into(profiles).insertReturning(
      ProfilesCompanion.insert(
        name: name.trim(),
        ageBand: ageBand,
        avatar: Value(avatar),
      ),
    );
  }

  Future<void> updateProfile(Profile profile) =>
      update(profiles).replace(profile.copyWith(name: profile.name.trim()));

  /// Deletes a profile and its progress.
  Future<void> deleteProfile(int id) => transaction(() async {
    await (delete(attempts)..where((t) => t.profileId.equals(id))).go();
    await (delete(playDays)..where((t) => t.profileId.equals(id))).go();
    await (delete(profiles)..where((t) => t.id.equals(id))).go();
  });

  Future<String?> readSetting(String key) async {
    final row = await (select(
      settingEntries,
    )..where((t) => t.key.equals(key))).getSingleOrNull();
    return row?.value;
  }

  Future<void> writeSetting(String key, String value) {
    return into(settingEntries).insertOnConflictUpdate(
      SettingEntriesCompanion.insert(key: key, value: value),
    );
  }

  Future<void> recordAttempt({
    int? profileId,
    required String skillId,
    required String sessionId,
    required bool correct,
  }) {
    return into(attempts).insert(
      AttemptsCompanion.insert(
        profileId: Value(profileId),
        skillId: skillId,
        sessionId: sessionId,
        correct: correct,
      ),
    );
  }

  /// Scores per play session for one skill, oldest first.
  Future<List<SessionScore>> sessionScores(
    String skillId, {
    int? profileId,
  }) async {
    final rows =
        await (select(attempts)
              ..where(
                (t) =>
                    t.skillId.equals(skillId) &
                    (profileId == null
                        ? t.profileId.isNull()
                        : t.profileId.equals(profileId)),
              )
              ..orderBy([(t) => OrderingTerm.asc(t.id)]))
            .get();
    final bySession = <String, List<bool>>{};
    for (final row in rows) {
      bySession.putIfAbsent(row.sessionId, () => []).add(row.correct);
    }
    return [
      for (final answers in bySession.values)
        SessionScore(
          correct: answers.where((c) => c).length,
          total: answers.length,
        ),
    ];
  }

  Future<bool> isSkillMastered(String skillId, {int? profileId}) async =>
      isMastered(await sessionScores(skillId, profileId: profileId));

  /// Local date key used by [PlayDays].
  static String dayKey(DateTime time) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${time.year}-${two(time.month)}-${two(time.day)}';
  }

  /// Adds [seconds] of play to [profileId] on [day].
  Future<void> addPlaySeconds(int profileId, String day, int seconds) =>
      customStatement(
        'INSERT INTO play_days (profile_id, day, seconds) VALUES (?, ?, ?) '
        'ON CONFLICT (profile_id, day) DO UPDATE '
        'SET seconds = seconds + excluded.seconds',
        [profileId, day, seconds],
      );

  /// Gives [profileId] [seconds] more play time on [day].
  Future<void> addExtraSeconds(int profileId, String day, int seconds) =>
      customStatement(
        'INSERT INTO play_days (profile_id, day, extra_seconds) '
        'VALUES (?, ?, ?) ON CONFLICT (profile_id, day) DO UPDATE '
        'SET extra_seconds = extra_seconds + excluded.extra_seconds',
        [profileId, day, seconds],
      );

  /// Adds [seconds] of watching Yako TV to [profileId] on [day].
  Future<void> addTvSeconds(int profileId, String day, int seconds) =>
      customStatement(
        'INSERT INTO play_days (profile_id, day, tv_seconds) '
        'VALUES (?, ?, ?) ON CONFLICT (profile_id, day) DO UPDATE '
        'SET tv_seconds = tv_seconds + excluded.tv_seconds',
        [profileId, day, seconds],
      );

  /// One child's play time on one day, or null if they did not play.
  Future<PlayDay?> playDay(int profileId, String day) =>
      (select(playDays)
            ..where((t) => t.profileId.equals(profileId) & t.day.equals(day)))
          .getSingleOrNull();

  /// One child's play days from [fromDay] on, oldest first.
  Future<List<PlayDay>> playDaysSince(int profileId, String fromDay) =>
      (select(playDays)
            ..where(
              (t) =>
                  t.profileId.equals(profileId) &
                  t.day.isBiggerOrEqualValue(fromDay),
            )
            ..orderBy([(t) => OrderingTerm.asc(t.day)]))
          .get();

  /// Every skill one child has practised, with its scores per session.
  Future<Map<String, List<SessionScore>>> skillScores(int profileId) async {
    final rows =
        await (select(attempts)
              ..where((t) => t.profileId.equals(profileId))
              ..orderBy([(t) => OrderingTerm.asc(t.id)]))
            .get();
    final bySkill = <String, Map<String, List<bool>>>{};
    for (final row in rows) {
      bySkill
          .putIfAbsent(row.skillId, () => {})
          .putIfAbsent(row.sessionId, () => [])
          .add(row.correct);
    }
    return {
      for (final MapEntry(key: skill, value: sessions) in bySkill.entries)
        skill: [
          for (final answers in sessions.values)
            SessionScore(
              correct: answers.where((c) => c).length,
              total: answers.length,
            ),
        ],
    };
  }
}
