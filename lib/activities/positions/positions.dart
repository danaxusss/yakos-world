import 'dart:math';

import '../../profiles/age_band.dart';
import '../tap_choice/tap_choice_session.dart';

/// Where an animal can be, compared with the crate.
enum Place { on, under, inside, nextTo }

/// The places a band learns: "on" and "under" first, then "in", then
/// "next to".
List<Place> placesFor(AgeBand band) => switch (band) {
  AgeBand.littleExplorers => const [Place.on, Place.under],
  AgeBand.curiousMinds => const [Place.on, Place.under, Place.inside],
  AgeBand.youngLearners || AgeBand.brightStars => Place.values,
};

/// How many scenes to choose from.
int placeChoicesFor(AgeBand band) => switch (band) {
  AgeBand.littleExplorers => 2,
  AgeBand.curiousMinds || AgeBand.youngLearners => 3,
  AgeBand.brightStars => 4,
};

/// One round: the same animal in a few places; one is the place asked for.
class PlaceRound {
  const PlaceRound({
    required this.animal,
    required this.choices,
    required this.answer,
  });

  final String animal;
  final List<Place> choices;
  final int answer;

  Place get target => choices[answer];
}

/// Game logic of "Where is it?": the child hears a place word ("on the
/// crate") and taps the scene that shows it. Idea from GCompris
/// "Positions", rebuilt from scratch.
class PlacesSession {
  PlacesSession({
    required this.band,
    required List<String> animals,
    this.totalRounds = 5,
    Random? random,
  }) : assert(totalRounds > 0),
       assert(animals.isNotEmpty),
       _animals = List.of(animals),
       _random = random ?? Random() {
    _current = _makeRound(null);
  }

  final AgeBand band;
  final int totalRounds;
  final List<String> _animals;
  final Random _random;
  late PlaceRound _current;
  int _roundIndex = 0;
  int _finished = 0;
  int _wrongTaps = 0;
  bool _solved = false;

  bool get errorless => band.errorless;
  PlaceRound get current => _current;
  int get roundIndex => _roundIndex;
  int get finishedRounds => _finished;
  bool get isSolved => _solved;
  bool get isFinished => _finished >= totalRounds;
  bool get firstTry => _wrongTaps == 0;

  PlaceRound _makeRound(PlaceRound? previous) {
    final places = placesFor(band);
    final count = min(placeChoicesFor(band), places.length);
    final targets = [
      for (final p in places)
        if (p != previous?.target) p,
    ];
    final target = targets[_random.nextInt(targets.length)];
    final others = [
      for (final p in places)
        if (p != target) p,
    ]..shuffle(_random);
    final choices = [target, ...others.take(count - 1)]..shuffle(_random);
    final animals = [
      for (final a in _animals)
        if (a != previous?.animal || _animals.length == 1) a,
    ];
    return PlaceRound(
      animal: animals[_random.nextInt(animals.length)],
      choices: choices,
      answer: choices.indexOf(target),
    );
  }

  TapOutcome tap(int index) {
    if (_solved || isFinished) return TapOutcome.ignored;
    if (index == _current.answer) {
      _solved = true;
      _finished++;
      return TapOutcome.correct;
    }
    _wrongTaps++;
    return errorless ? TapOutcome.explored : TapOutcome.tryAgain;
  }

  void next() {
    assert(_solved, 'Solve the round first.');
    if (isFinished) return;
    _roundIndex++;
    _solved = false;
    _wrongTaps = 0;
    _current = _makeRound(_current);
  }
}
