import 'dart:math';

/// The code colours. Each has its own shape, so the game also works for
/// children who do not see colours well.
enum CodeColour { red, blue, yellow, green }

/// Feedback for one guess: [stars] pegs are the right colour in the right
/// place, [circles] the right colour in the wrong place.
typedef CodeScore = ({int stars, int circles});

/// Scores [guess] against [code] (Mastermind rules, written from scratch).
/// Each peg of the code counts at most once.
CodeScore scoreGuess(List<CodeColour> code, List<CodeColour> guess) {
  assert(code.length == guess.length);
  var stars = 0;
  final left = <CodeColour, int>{};
  final unmatched = <CodeColour>[];
  for (var i = 0; i < code.length; i++) {
    if (code[i] == guess[i]) {
      stars++;
    } else {
      left[code[i]] = (left[code[i]] ?? 0) + 1;
      unmatched.add(guess[i]);
    }
  }
  var circles = 0;
  for (final c in unmatched) {
    final n = left[c] ?? 0;
    if (n > 0) {
      circles++;
      left[c] = n - 1;
    }
  }
  return (stars: stars, circles: circles);
}

/// A secret code of [slots] different colours from the first [colours].
List<CodeColour> makeCode(Random random, {int colours = 3, int slots = 3}) {
  assert(slots <= colours && colours <= CodeColour.values.length);
  final pool = CodeColour.values.take(colours).toList()..shuffle(random);
  return pool.take(slots).toList();
}

/// Number of colours in round [round] (0-based): three, then four from
/// the third round on.
int codeColoursFor(int round) => round < 2 ? 3 : 4;

/// After this many guesses a hint shows one right peg.
const int codeHintAfter = 5;

/// One guess and its feedback.
class CodeGuess {
  const CodeGuess(this.colours, this.score);
  final List<CodeColour> colours;
  final CodeScore score;
}

/// A few rounds of the colour code breaker. Unlimited guesses, no timer.
class CodeSession {
  CodeSession({this.slots = 3, this.totalRounds = 3, Random? random})
    : _random = random ?? Random() {
    _newCode();
  }

  final int slots;
  final int totalRounds;
  final Random _random;

  late List<CodeColour> _code;
  int _index = 0;
  final List<CodeGuess> _guesses = [];
  final List<CodeColour?> _current = [];

  /// Slots shown as hints: their colour is given and locked.
  final Set<int> _hinted = {};

  List<CodeColour> get code => List.unmodifiable(_code);
  int get roundIndex => _index;
  int get colourCount => codeColoursFor(_index);
  List<CodeColour> get palette => CodeColour.values.take(colourCount).toList();
  List<CodeGuess> get guesses => List.unmodifiable(_guesses);
  List<CodeColour?> get current => List.unmodifiable(_current);
  Set<int> get hinted => Set.unmodifiable(_hinted);
  bool get isFull => _current.every((c) => c != null);
  bool get isSolved =>
      _guesses.isNotEmpty && _guesses.last.score.stars == slots;
  int get finishedRounds => _index + (isSolved ? 1 : 0);
  bool get isFinished => isSolved && _index + 1 >= totalRounds;

  void _newCode() {
    _code = makeCode(_random, colours: colourCount, slots: slots);
    _guesses.clear();
    _hinted.clear();
    _current
      ..clear()
      ..addAll(List<CodeColour?>.filled(slots, null));
  }

  /// Puts [colour] in the first empty slot. Returns false when full.
  bool pick(CodeColour colour) {
    if (isSolved) return false;
    final i = _current.indexOf(null);
    if (i < 0) return false;
    _current[i] = colour;
    return true;
  }

  /// Empties [slot], unless it holds a hint.
  bool clear(int slot) {
    if (isSolved || _hinted.contains(slot) || _current[slot] == null) {
      return false;
    }
    _current[slot] = null;
    return true;
  }

  /// Scores the current guess. Returns null while a slot is empty.
  CodeScore? check() {
    if (isSolved || !isFull) return null;
    final guess = _current.cast<CodeColour>().toList();
    final score = scoreGuess(_code, guess);
    _guesses.add(CodeGuess(guess, score));
    if (score.stars != slots) {
      // Keep the hinted pegs; clear the rest for the next try.
      for (var i = 0; i < slots; i++) {
        if (!_hinted.contains(i)) _current[i] = null;
      }
    }
    return score;
  }

  /// Whether a new hint is due: after every [codeHintAfter] tries, while
  /// some slot is still not hinted.
  bool get hintDue =>
      !isSolved &&
      _guesses.isNotEmpty &&
      _guesses.length % codeHintAfter == 0 &&
      _hinted.length < _guesses.length ~/ codeHintAfter &&
      _hinted.length < slots - 1;

  /// Gives one slot's colour and locks it. Returns the slot, or null.
  int? hint() {
    if (!hintDue) return null;
    final open = [
      for (var i = 0; i < slots; i++)
        if (!_hinted.contains(i)) i,
    ];
    final slot = open[_random.nextInt(open.length)];
    _hinted.add(slot);
    // Move the hinted colour out of any other slot it was in.
    for (var i = 0; i < slots; i++) {
      if (!_hinted.contains(i)) _current[i] = null;
    }
    _current[slot] = _code[slot];
    return slot;
  }

  /// Starts the next round.
  void next() {
    if (!isSolved || isFinished) return;
    _index++;
    _newCode();
  }
}
