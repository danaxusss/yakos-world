import '../data/app_database.dart';
import '../learning/mastery.dart';

/// One skill, split into its area (for example `en.letter_sound`) and its
/// item (for example `s`).
class SkillRef {
  SkillRef(this.id)
    : area = id.contains('.') ? id.substring(0, id.lastIndexOf('.')) : id,
      item = id.contains('.') ? id.substring(id.lastIndexOf('.') + 1) : '';

  final String id;
  final String area;
  final String item;

  /// The language part of [area] (`en`, `ar`, `fr`), or null for skills
  /// that do not depend on a language, like counting.
  String? get language {
    final first = area.split('.').first;
    return const {'en', 'ar', 'fr'}.contains(first) ? first : null;
  }

  /// The kind of skill without the language, for example `letter_sound`.
  String get kind {
    final parts = area.split('.');
    return language == null ? parts.last : parts.skip(1).join('.');
  }
}

/// What the parent dashboard shows for one child.
class ProgressSummary {
  ProgressSummary({
    required this.week,
    required this.mastered,
    required this.practising,
  });

  /// Builds the summary for the 7 days ending on [today].
  factory ProgressSummary.from({
    required DateTime today,
    required List<PlayDay> playDays,
    required Map<String, List<SessionScore>> skills,
  }) {
    final seconds = {for (final d in playDays) d.day: d.seconds};
    final start = DateTime(today.year, today.month, today.day - 6);
    final week = [
      for (var i = 0; i < 7; i++)
        () {
          final date = DateTime(start.year, start.month, start.day + i);
          return (
            date,
            Duration(seconds: seconds[AppDatabase.dayKey(date)] ?? 0),
          );
        }(),
    ];
    final mastered = <SkillRef>[];
    final practising = <SkillRef>[];
    for (final MapEntry(:key, :value) in skills.entries) {
      (isMastered(value) ? mastered : practising).add(SkillRef(key));
    }
    return ProgressSummary(
      week: week,
      mastered: mastered,
      practising: practising,
    );
  }

  /// Loads one child's summary from the local database.
  static Future<ProgressSummary> load(
    AppDatabase db,
    int profileId, {
    DateTime? today,
  }) async {
    final now = today ?? DateTime.now();
    final from = DateTime(now.year, now.month, now.day - 6);
    return ProgressSummary.from(
      today: now,
      playDays: await db.playDaysSince(profileId, AppDatabase.dayKey(from)),
      skills: await db.skillScores(profileId),
    );
  }

  /// Play time on each of the last 7 days, oldest first; today is last.
  final List<(DateTime, Duration)> week;
  final List<SkillRef> mastered;
  final List<SkillRef> practising;

  Duration get today => week.last.$2;
  Duration get weekTotal => week.fold(Duration.zero, (a, d) => a + d.$2);
}
