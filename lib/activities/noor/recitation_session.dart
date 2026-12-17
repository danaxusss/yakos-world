import 'surah_pack.dart';

/// What the read-along is doing with the current ayah.
enum RecitationPhase {
  /// Nothing is playing.
  idle,

  /// The qari recites the ayah (or, before clips exist, it is highlighted).
  listening,

  /// A quiet pause so the child can repeat the ayah.
  repeating,

  /// Every ayah was heard: only encouragement, never a score.
  finished,
}

/// Listen-and-repeat logic for one surah, free of UI. No timers that the
/// child races against, no losing: the child can pause, tap any ayah, or
/// listen again.
class RecitationSession {
  RecitationSession(this.surah);

  final Surah surah;
  int _index = 0;
  RecitationPhase _phase = RecitationPhase.idle;

  int get index => _index;
  Ayah get current => surah.ayat[_index];
  RecitationPhase get phase => _phase;
  bool get isPlaying =>
      _phase == RecitationPhase.listening ||
      _phase == RecitationPhase.repeating;
  bool get isFinished => _phase == RecitationPhase.finished;

  /// Starts (or restarts) listening at [index], the first ayah by default.
  void play({int? from}) {
    if (from != null) {
      RangeError.checkValidIndex(from, surah.ayat);
      _index = from;
    } else if (isFinished) {
      _index = 0;
    }
    _phase = RecitationPhase.listening;
  }

  void pause() {
    if (isPlaying) _phase = RecitationPhase.idle;
  }

  /// The ayah was recited: now it is the child's turn to repeat it.
  void recited() {
    if (_phase == RecitationPhase.listening) {
      _phase = RecitationPhase.repeating;
    }
  }

  /// The repeat pause is over: go to the next ayah, or finish.
  /// Returns true when the whole surah has been heard.
  bool repeated() {
    if (_phase != RecitationPhase.repeating) return false;
    if (_index == surah.ayat.length - 1) {
      _phase = RecitationPhase.finished;
      return true;
    }
    _index++;
    _phase = RecitationPhase.listening;
    return false;
  }

  /// How long to highlight an ayah when there is no recitation clip yet.
  Duration get readAlongTime =>
      Duration(milliseconds: 1200 + 700 * current.wordCount);

  /// The quiet pause for the child to repeat: about as long as the ayah.
  Duration get repeatTime =>
      Duration(milliseconds: 1500 + 600 * current.wordCount);
}

/// How many times each child has listened to each surah, kept on the device
/// in the settings table. Shown as stars: a simple memorisation tracker.
abstract final class SurahProgress {
  static String key(int? profileId, int surah) =>
      'noor.surahListens.${profileId ?? 0}.$surah';

  /// Stars shown on a surah tile.
  static int stars(int listens) => listens.clamp(0, maxStars);

  static const int maxStars = 5;
}
