/// Adaptive difficulty from the plan: the level goes up after 3 wins in a row
/// and down after 2 struggles in a row.
///
/// A round is a win when the child's first tap is right, and a struggle
/// otherwise. Nothing is ever shown to the child as a failure.
class AdaptiveDifficulty {
  const AdaptiveDifficulty({
    this.level = minLevel,
    this.winStreak = 0,
    this.struggleStreak = 0,
  }) : assert(level >= minLevel && level <= maxLevel);

  static const int minLevel = 1;
  static const int maxLevel = 3;
  static const int winsToLevelUp = 3;
  static const int strugglesToLevelDown = 2;

  final int level;
  final int winStreak;
  final int struggleStreak;

  /// Number of letters to choose from at this level: 2, 3 or 4.
  int get choices => level + 1;

  AdaptiveDifficulty afterRound({required bool win}) {
    if (win) {
      final wins = winStreak + 1;
      if (wins >= winsToLevelUp && level < maxLevel) {
        return AdaptiveDifficulty(level: level + 1);
      }
      return AdaptiveDifficulty(level: level, winStreak: wins);
    }
    final struggles = struggleStreak + 1;
    if (struggles >= strugglesToLevelDown && level > minLevel) {
      return AdaptiveDifficulty(level: level - 1);
    }
    return AdaptiveDifficulty(level: level, struggleStreak: struggles);
  }
}
