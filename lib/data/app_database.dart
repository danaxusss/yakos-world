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

/// The app's local SQLite database. Everything is written here first; any
/// future cloud sync is opt-in by a parent and reads from this database.
@DriftDatabase(tables: [SettingEntries, Profiles, Attempts])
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
  int get schemaVersion => 2;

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
}
