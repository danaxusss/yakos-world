/// Correct and total answers for one skill in one play session.
class SessionScore {
  const SessionScore({required this.correct, required this.total})
    : assert(correct >= 0 && total >= correct);

  final int correct;
  final int total;

  double get ratio => total == 0 ? 0 : correct / total;
}

/// Mastery rule from the plan: a skill is mastered after 3 sessions with 80%
/// or more correct.
const int sessionsForMastery = 3;
const double masteryThreshold = 0.8;

bool isMastered(Iterable<SessionScore> sessions) {
  final good = sessions.where(
    (s) => s.total > 0 && s.ratio >= masteryThreshold,
  );
  return good.length >= sessionsForMastery;
}
