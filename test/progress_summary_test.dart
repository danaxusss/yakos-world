import 'package:flutter_test/flutter_test.dart';
import 'package:yakos_world/data/app_database.dart';
import 'package:yakos_world/learning/mastery.dart';
import 'package:yakos_world/parent/progress_summary.dart';

void main() {
  test('skill ids split into language, kind and item', () {
    final letter = SkillRef('ar.letter_sound.ba');
    expect(letter.language, 'ar');
    expect(letter.kind, 'letter_sound');
    expect(letter.item, 'ba');
    final count = SkillRef('math.count.7');
    expect(count.language, isNull);
    expect(count.kind, 'count');
    expect(count.item, '7');
  });

  test('a week of play time and mastered skills', () {
    const good = SessionScore(correct: 5, total: 5);
    const poor = SessionScore(correct: 1, total: 5);
    final summary = ProgressSummary.from(
      today: DateTime(2027, 3, 2, 18),
      playDays: [
        PlayDay(
          profileId: 1,
          day: '2027-02-24',
          seconds: 999,
          extraSeconds: 0,
          tvSeconds: 0,
        ),
        PlayDay(
          profileId: 1,
          day: '2027-02-25',
          seconds: 60,
          extraSeconds: 0,
          tvSeconds: 0,
        ),
        PlayDay(
          profileId: 1,
          day: '2027-03-02',
          seconds: 300,
          extraSeconds: 0,
          tvSeconds: 0,
        ),
      ],
      skills: {
        'en.letter_sound.s': [good, good, good],
        'en.letter_sound.a': [good, poor],
      },
    );
    expect(summary.week.length, 7);
    expect(summary.week.first.$1, DateTime(2027, 2, 24));
    expect(summary.today, const Duration(minutes: 5));
    expect(summary.weekTotal, const Duration(seconds: 1359));
    expect(summary.mastered.map((s) => s.item), ['s']);
    expect(summary.practising.map((s) => s.item), ['a']);
  });
}
