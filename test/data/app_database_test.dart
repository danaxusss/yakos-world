import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakos_world/data/app_database.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('settings round-trip and overwrite', () async {
    expect(await db.readSetting('locale'), isNull);
    await db.writeSetting('locale', 'ar');
    await db.writeSetting('locale', 'fr');
    expect(await db.readSetting('locale'), 'fr');
  });

  test('attempts group into session scores and drive mastery', () async {
    const skill = 'en.letter_sound.s';
    for (final session in ['1', '2', '3']) {
      await db.recordAttempt(skillId: skill, sessionId: session, correct: true);
      await db.recordAttempt(skillId: skill, sessionId: session, correct: true);
    }
    await db.recordAttempt(
      skillId: 'en.letter_sound.a',
      sessionId: '1',
      correct: false,
    );

    final scores = await db.sessionScores(skill);
    expect(scores.length, 3);
    expect(scores.every((s) => s.correct == 2 && s.total == 2), isTrue);
    expect(await db.isSkillMastered(skill), isTrue);
    expect(await db.isSkillMastered('en.letter_sound.a'), isFalse);
  });

  test('at most 6 profiles; names are trimmed', () async {
    for (var i = 0; i < AppDatabase.maxProfiles; i++) {
      await db.addProfile(name: ' Child $i ', ageBand: 'curiousMinds');
    }
    expect((await db.allProfiles()).first.name, 'Child 0');
    expect(
      () => db.addProfile(name: 'One more', ageBand: 'curiousMinds'),
      throwsStateError,
    );
  });

  test('progress is per profile and deleted with it', () async {
    final a = await db.addProfile(name: 'A', ageBand: 'curiousMinds');
    final b = await db.addProfile(name: 'B', ageBand: 'curiousMinds');
    const skill = 'ar.letter_sound.ba';
    for (final s in ['1', '2', '3']) {
      await db.recordAttempt(
        profileId: a.id,
        skillId: skill,
        sessionId: s,
        correct: true,
      );
    }
    expect(await db.isSkillMastered(skill, profileId: a.id), isTrue);
    expect(await db.isSkillMastered(skill, profileId: b.id), isFalse);

    await db.deleteProfile(a.id);
    expect((await db.allProfiles()).map((p) => p.name), ['B']);
    expect(await db.sessionScores(skill, profileId: a.id), isEmpty);
  });

  test('upgrades a version 1 database and keeps its data', () async {
    await db.close();
    final v1 = NativeDatabase.memory(
      setup: (raw) {
        raw.execute(
          'CREATE TABLE setting_entries (key TEXT NOT NULL PRIMARY KEY, '
          'value TEXT NOT NULL)',
        );
        raw.execute(
          'CREATE TABLE attempts (id INTEGER NOT NULL PRIMARY KEY '
          'AUTOINCREMENT, skill_id TEXT NOT NULL, session_id TEXT NOT NULL, '
          'correct INTEGER NOT NULL CHECK (correct IN (0, 1)), '
          'created_at INTEGER NOT NULL DEFAULT (CAST(strftime(\'%s\', '
          'CURRENT_TIMESTAMP) AS INTEGER)))',
        );
        raw.execute("INSERT INTO setting_entries VALUES ('locale', 'ar')");
        raw.execute(
          "INSERT INTO attempts (skill_id, session_id, correct) "
          "VALUES ('en.letter_sound.s', '1', 1)",
        );
        raw.execute('PRAGMA user_version = 1');
      },
    );
    db = AppDatabase(v1);
    expect(await db.readSetting('locale'), 'ar');
    expect((await db.sessionScores('en.letter_sound.s')).single.correct, 1);
    final child = await db.addProfile(name: 'Y', ageBand: 'littleExplorers');
    await db.recordAttempt(
      profileId: child.id,
      skillId: 'en.letter_sound.s',
      sessionId: '2',
      correct: true,
    );
    expect(
      await db.sessionScores('en.letter_sound.s', profileId: child.id),
      hasLength(1),
    );
  });
}
