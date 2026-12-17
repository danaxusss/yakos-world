import 'dart:math';

import '../../profiles/age_band.dart';
import 'scene_choice_pack.dart';

/// How many answers to show: two for toddlers, up to four for older children.
int sceneChoicesFor(AgeBand band) => switch (band) {
  AgeBand.littleExplorers => 2,
  AgeBand.curiousMinds => 3,
  AgeBand.youngLearners || AgeBand.brightStars => 4,
};

enum SceneOutcome {
  /// The right answer: praise, then the next scene.
  correct,

  /// Another answer: it is named, and the child looks again. Never a
  /// failure.
  tryAgain,

  /// Toddler mode: another answer is named and the right one glows.
  explored,

  /// The scene is already solved.
  ignored,
}

/// Game logic of the scene-choice template: a few scenes in random order,
/// each with the right answer and some others in random places.
class SceneChoiceSession {
  SceneChoiceSession({
    required this.pack,
    int rounds = 5,
    int choices = 3,
    this.errorless = false,
    bool stories = true,
    Random? random,
  }) : assert(rounds > 0),
       assert(choices >= 2),
       _random = random ?? Random(),
       _choices = min(choices, pack.choices.length) {
    // Toddlers look at pictures; stories are for children who listen longer.
    final pictures = pack.scenes.where((s) => !s.isStory).toList();
    final pool = stories || pictures.isEmpty ? [...pack.scenes] : pictures;
    scenes = (pool..shuffle(_random)).take(min(rounds, pool.length)).toList();
    _arrange();
  }

  final SceneChoicePack pack;
  final bool errorless;
  final Random _random;
  final int _choices;
  late final List<Scene> scenes;
  late List<SceneChoiceOption> options;
  int _index = 0;
  bool _solved = false;
  int wrongTaps = 0;

  Scene get current => scenes[_index];
  int get index => _index;
  bool get isSolved => _solved;
  bool get isFinished => _solved && _index == scenes.length - 1;
  SceneChoiceOption get answer => pack.choice(current.answer);

  void _arrange() {
    final right = answer;
    final others = pack.choices.where((c) => c.id != right.id).toList()
      ..shuffle(_random);
    options = [right, ...others.take(_choices - 1)]..shuffle(_random);
    wrongTaps = 0;
  }

  SceneOutcome tap(SceneChoiceOption option) {
    if (_solved) return SceneOutcome.ignored;
    if (option.id == current.answer) {
      _solved = true;
      return SceneOutcome.correct;
    }
    wrongTaps++;
    return errorless ? SceneOutcome.explored : SceneOutcome.tryAgain;
  }

  /// Goes to the next scene. Call once the scene is solved.
  void next() {
    assert(_solved, 'Solve the scene first.');
    if (isFinished) return;
    _index++;
    _solved = false;
    _arrange();
  }
}
