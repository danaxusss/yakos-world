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

/// One answered round: which skill, whether the first tap was right, and
/// which play session it belonged to. Stays on the device.
class Attempts extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get skillId => text()();
  TextColumn get sessionId => text()();
  BoolColumn get correct => boolean()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// The app's local SQLite database. Everything is written here first; any
/// future cloud sync is opt-in by a parent and reads from this database.
@DriftDatabase(tables: [SettingEntries, Attempts])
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
  int get schemaVersion => 1;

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
    required String skillId,
    required String sessionId,
    required bool correct,
  }) {
    return into(attempts).insert(
      AttemptsCompanion.insert(
        skillId: skillId,
        sessionId: sessionId,
        correct: correct,
      ),
    );
  }

  /// Scores per play session for one skill, oldest first.
  Future<List<SessionScore>> sessionScores(String skillId) async {
    final rows =
        await (select(attempts)
              ..where((t) => t.skillId.equals(skillId))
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

  Future<bool> isSkillMastered(String skillId) async =>
      isMastered(await sessionScores(skillId));
}
