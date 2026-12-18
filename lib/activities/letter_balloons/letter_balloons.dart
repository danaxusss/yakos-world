import 'dart:math';

import '../../content/letter_sounds_pack.dart';
import '../../profiles/age_band.dart';

/// The Arabic tatweel (kashida), used to show a letter's joined forms on its
/// own: `بـ` (initial), `ـبـ` (medial), `ـب` (final).
const String tatweel = '\u0640';

/// Arabic letters that never join the letter after them, so they have no
/// initial or medial form.
const Set<String> nonJoiningLetters = {
  'ا', 'أ', 'إ', 'آ', 'د', 'ذ', 'ر', 'ز', 'و', 'ؤ', 'ة', 'ء', //
};

/// The forms of an Arabic letter, written so any Arabic font shapes them:
/// isolated, initial, medial and final (only isolated and final for letters
/// that do not join forward, such as د).
List<String> arabicLetterForms(String glyph) {
  if (nonJoiningLetters.contains(glyph)) return [glyph, '$tatweel$glyph'];
  return [glyph, '$glyph$tatweel', '$tatweel$glyph$tatweel', '$tatweel$glyph'];
}

/// One balloon in the sky: a letter, in one of its forms. [serial] tells
/// two balloons with the same letter apart.
class BalloonLetter implements ChoiceItem {
  const BalloonLetter({
    required this.letter,
    required this.form,
    required this.serial,
  });

  final LetterItem letter;
  final String form;
  final int serial;

  @override
  String get id => '${letter.id}#$serial';

  @override
  String get glyph => form;

  @override
  String toString() => 'BalloonLetter($form, $serial)';
}

enum BalloonOutcome {
  /// A balloon with the right letter: pop it, and keep going.
  hit,

  /// The last right balloon of the round: celebrate, then the next letter.
  roundComplete,

  /// Another letter: gentle wobble and the sound again. Never a failure.
  tryAgain,

  /// Toddler mode: another letter pops and is named. Still a good tap.
  explored,

  /// The round is over or the game finished: the tap is ignored.
  ignored,
}

/// How many right balloons to pop in one round.
int popsFor(AgeBand band) => switch (band) {
  AgeBand.littleExplorers => 2,
  AgeBand.curiousMinds || AgeBand.youngLearners => 3,
  AgeBand.brightStars => 4,
};

/// How many other letters float in the sky with the right one.
int otherLettersFor(AgeBand band) => switch (band) {
  AgeBand.littleExplorers => 1,
  AgeBand.curiousMinds => 2,
  AgeBand.youngLearners => 3,
  AgeBand.brightStars => 4,
};

/// Game logic of "Letter balloons", free of UI: which balloon floats up
/// next, and what each pop means. Balloons that float away come back, so
/// there is never a rush.
class LetterBalloonsSession {
  LetterBalloonsSession({
    required List<LetterItem> letters,
    required this.band,
    this.letterForms = false,
    this.totalRounds = 4,
    Random? random,
  }) : assert(letters.length >= 2),
       assert(totalRounds > 0),
       _letters = List.unmodifiable(letters),
       _random = random ?? Random() {
    _startRound(previous: null);
  }

  final List<LetterItem> _letters;
  final AgeBand band;

  /// Arabic from age 4: right balloons show the letter in any of its forms
  /// (isolated, initial, medial, final).
  final bool letterForms;
  final int totalRounds;
  final Random _random;
  late LetterItem _target;
  late List<LetterItem> _others;
  int _popped = 0;
  int _wrongTaps = 0;
  int _roundIndex = 0;
  int _finished = 0;
  int _serial = 0;
  bool _roundDone = false;

  LetterItem get target => _target;
  List<LetterItem> get others => List.unmodifiable(_others);
  int get popsNeeded => popsFor(band);
  int get popped => _popped;
  int get roundIndex => _roundIndex;
  int get finishedRounds => _finished;
  bool get isRoundDone => _roundDone;
  bool get isFinished => _finished >= totalRounds;
  bool get firstTry => _wrongTaps == 0;

  /// Toddler mode (ages 2–3): every tap is a good tap.
  bool get errorless => band.errorless;

  void _startRound({required LetterItem? previous}) {
    final targets = _letters.where((l) => l.id != previous?.id).toList();
    _target = targets[_random.nextInt(targets.length)];
    _others =
        (_letters.where((l) => l.id != _target.id).toList()..shuffle(_random))
            .take(otherLettersFor(band))
            .toList();
    _popped = 0;
    _wrongTaps = 0;
    _roundDone = false;
  }

  /// The next balloon to float up. When no right balloon is in the sky
  /// ([targetsVisible] is 0), it is always a right one.
  BalloonLetter nextBalloon({required int targetsVisible}) {
    final right = targetsVisible == 0 || _random.nextDouble() < 0.4;
    final letter = right ? _target : _others[_random.nextInt(_others.length)];
    final forms = letterForms
        ? arabicLetterForms(letter.glyph)
        : [letter.glyph];
    return BalloonLetter(
      letter: letter,
      form: forms[_random.nextInt(forms.length)],
      serial: _serial++,
    );
  }

  BalloonOutcome tap(BalloonLetter balloon) {
    if (_roundDone || isFinished) return BalloonOutcome.ignored;
    if (balloon.letter.id == _target.id) {
      _popped++;
      if (_popped < popsNeeded) return BalloonOutcome.hit;
      _roundDone = true;
      _finished++;
      return BalloonOutcome.roundComplete;
    }
    _wrongTaps++;
    return errorless ? BalloonOutcome.explored : BalloonOutcome.tryAgain;
  }

  /// Starts the next round with another letter. Call once a round is done.
  void next() {
    assert(_roundDone, 'Finish the round first.');
    if (isFinished) return;
    _roundIndex++;
    _startRound(previous: _target);
  }
}

/// How fast balloons rise (logical px per second): slow for toddlers.
double balloonSpeedFor(AgeBand band) => switch (band) {
  AgeBand.littleExplorers => 70,
  AgeBand.curiousMinds => 90,
  AgeBand.youngLearners => 110,
  AgeBand.brightStars => 130,
};
