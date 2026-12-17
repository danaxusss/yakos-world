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
}
