import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakos_world/data/app_database.dart';

void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('day keys are local dates with two-digit months', () {
    expect(AppDatabase.dayKey(DateTime(2027, 3, 4, 23, 59)), '2027-03-04');
  });

  test('play seconds and extra time add up per child and day', () async {
    final a = await db.addProfile(name: 'A', ageBand: 'curiousMinds');
    final b = await db.addProfile(name: 'B', ageBand: 'curiousMinds');
    await db.addPlaySeconds(a.id, '2027-01-01', 10);
    await db.addPlaySeconds(a.id, '2027-01-01', 20);
    await db.addExtraSeconds(a.id, '2027-01-01', 600);
    await db.addPlaySeconds(a.id, '2027-01-02', 5);
    await db.addPlaySeconds(b.id, '2027-01-01', 7);

    final day = await db.playDay(a.id, '2027-01-01');
    expect(day!.seconds, 30);
    expect(day.extraSeconds, 600);
    expect((await db.playDay(b.id, '2027-01-01'))!.seconds, 7);
    expect(await db.playDay(b.id, '2027-01-02'), isNull);
    expect((await db.playDaysSince(a.id, '2027-01-02')).map((d) => d.seconds), [
      5,
    ]);

    await db.deleteProfile(a.id);
    expect(await db.playDay(a.id, '2027-01-01'), isNull);
  });

  test('skill scores group attempts by skill and session', () async {
    final a = await db.addProfile(name: 'A', ageBand: 'curiousMinds');
    for (final (skill, session, ok) in [
      ('s1', 'x', true),
      ('s1', 'x', false),
      ('s1', 'y', true),
      ('s2', 'x', true),
    ]) {
      await db.recordAttempt(
        profileId: a.id,
        skillId: skill,
        sessionId: session,
        correct: ok,
      );
    }
    final scores = await db.skillScores(a.id);
    expect(scores.keys, ['s1', 's2']);
    expect(scores['s1']!.map((s) => (s.correct, s.total)), [(1, 2), (1, 1)]);
  });
}
