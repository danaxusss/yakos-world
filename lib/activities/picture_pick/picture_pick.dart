import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';

import '../../content/letter_sounds_pack.dart';
import '../../profiles/age_band.dart';
import '../tap_choice/tap_choice_session.dart';
import 'picture_catalog.dart';

/// What the child looks at (or hears) before picking a picture.
sealed class PickPrompt {
  const PickPrompt();
}

/// A letter: shown big and said aloud ("What starts with sss?").
class LetterPrompt extends PickPrompt {
  const LetterPrompt(this.letter, {required this.soundClip});

  final LetterItem letter;
  final String soundClip;
}

/// A picture in colour; its shadow is among the choices.
class PicturePrompt extends PickPrompt {
  const PicturePrompt(this.picture);

  final PickPicture picture;
}

/// A group of pictures to remember. Then one goes away: [after] is what is
/// left, with `null` for an empty place when the places are kept.
class GroupPrompt extends PickPrompt {
  const GroupPrompt({required this.group, required this.after});

  final List<PickPicture> group;
  final List<PickPicture?> after;
}

/// One round of a picture-pick game.
class PickRound {
  PickRound({
    required this.prompt,
    required this.choices,
    required this.answer,
    required this.skill,
    this.silhouettes = false,
  }) : assert(answer >= 0 && answer < choices.length),
       assert(choices.map((c) => c.id).toSet().length == choices.length);

  final PickPrompt prompt;
  final List<PickPicture> choices;

  /// Index of the right picture in [choices].
  final int answer;

  /// Progress skill id, e.g. `logic.shadow.cat`.
  final String skill;

  /// The choices are drawn as shadows (black shapes).
  final bool silhouettes;

  PickPicture get right => choices[answer];
}

/// Makes the next round; [previous] is avoided so a round never repeats.
typedef PickMaker = PickRound Function(
  AgeBand band,
  Random random,
  PickRound? previous,
);

/// How many pictures to choose from: two for toddlers, four for ages 6–8.
int pickChoicesFor(AgeBand band) => switch (band) {
  AgeBand.littleExplorers => 2,
  AgeBand.curiousMinds || AgeBand.youngLearners => 3,
  AgeBand.brightStars => 4,
};

/// Game logic of the picture-pick template, free of UI: rounds, gentle
/// retries, and errorless play for toddlers.
class PicturePickSession {
  PicturePickSession({
    required this.makeRound,
    required this.band,
    this.totalRounds = 5,
    Random? random,
  }) : assert(totalRounds > 0),
       _random = random ?? Random() {
    _current = makeRound(band, _random, null);
  }

  final PickMaker makeRound;
  final AgeBand band;
  final int totalRounds;
  final Random _random;
  late PickRound _current;
  int _roundIndex = 0;
  int _wrongTaps = 0;
  int _finished = 0;
  bool _solved = false;

  /// Toddler mode (ages 2–3): every tap is a good tap.
  bool get errorless => band.errorless;
  PickRound get current => _current;
  int get roundIndex => _roundIndex;
  int get finishedRounds => _finished;
  bool get isSolved => _solved;
  bool get isFinished => _finished >= totalRounds;
  bool get firstTry => _wrongTaps == 0;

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

  /// Starts the next round. Call after a correct tap.
  void next() {
    assert(_solved, 'Solve the current round first.');
    if (isFinished) return;
    _roundIndex++;
    _solved = false;
    _wrongTaps = 0;
    _current = makeRound(band, _random, _current);
  }
}

T _pick<T>(List<T> list, Random random) => list[random.nextInt(list.length)];

/// Puts [right] among [others] at a random place.
(List<PickPicture>, int) _mix(
  PickPicture right,
  Iterable<PickPicture> others,
  Random random,
) {
  final choices = [right, ...others]..shuffle(random);
  return (choices, choices.indexOf(right));
}

/// Pictures other than [exclude], look-alikes (same category) first when
/// [similar], each group shuffled.
List<PickPicture> _others(
  List<PickPicture> pool,
  PickPicture target,
  Random random, {
  bool similar = false,
  Set<String> exclude = const {},
}) {
  final rest =
      pool.where((p) => p.id != target.id && !exclude.contains(p.id)).toList()
        ..shuffle(random);
  if (!similar) return rest;
  return [
    ...rest.where((p) => p.category == target.category),
    ...rest.where((p) => p.category != target.category),
  ];
}

/// "Find the shadow": a picture in colour, and shadows to choose from. From
/// age 4 the other shadows are look-alikes (animals among animals).
PickMaker shadowMaker(PictureCatalog catalog) => (band, random, previous) {
  final pool = catalog.pictures;
  final last = previous?.right.id;
  final target = _pick(pool.where((p) => p.id != last).toList(), random);
  final similar = band == AgeBand.youngLearners || band == AgeBand.brightStars;
  final others = _others(pool, target, random, similar: similar);
  final (choices, answer) = _mix(
    target,
    others.take(pickChoicesFor(band) - 1),
    random,
  );
  return PickRound(
    prompt: PicturePrompt(target),
    choices: choices,
    answer: answer,
    skill: 'logic.shadow.${target.id}',
    silhouettes: true,
  );
};

/// How many pictures to remember in "What's missing?".
int missingGroupSize(AgeBand band) => switch (band) {
  AgeBand.littleExplorers || AgeBand.curiousMinds => 3,
  AgeBand.youngLearners => 4,
  AgeBand.brightStars => 5,
};

/// "What's missing?": a group to remember, then one picture goes away.
/// Younger children see an empty place where it was; from age 4 the others
/// move about. For ages 6–8 a picture that is still there is among the
/// choices too.
PickMaker missingMaker(PictureCatalog catalog) => (band, random, previous) {
  final size = missingGroupSize(band);
  final group = ([...catalog.pictures]..shuffle(random)).take(size).toList();
  final hidden = random.nextInt(size);
  final missing = group[hidden];
  final keepPlaces =
      band == AgeBand.littleExplorers || band == AgeBand.curiousMinds;
  final after = <PickPicture?>[
    for (final (i, p) in group.indexed) i == hidden ? null : p,
  ];
  final List<PickPicture?> shown = keepPlaces
      ? after
      : (after.whereType<PickPicture>().toList()..shuffle(random));
  final count = pickChoicesFor(band);
  final groupIds = group.map((p) => p.id).toSet();
  final outside = _others(catalog.pictures, missing, random, exclude: groupIds);
  final others = <PickPicture>[
    if (band == AgeBand.brightStars)
      _pick(group.where((p) => p.id != missing.id).toList(), random),
  ];
  others.addAll(outside.take(count - 1 - others.length));
  final (choices, answer) = _mix(missing, others, random);
  return PickRound(
    prompt: GroupPrompt(group: group, after: shown),
    choices: choices,
    answer: answer,
    skill: 'logic.missing.$size',
  );
};

/// Pictures grouped by the letter of their first sound, for one language:
/// `assets/content/first_sound/<language>.json`.
class FirstSoundPack {
  FirstSoundPack({required this.language, required this.letters});

  factory FirstSoundPack.fromJson(Map<String, dynamic> json) {
    final language = json['language'];
    final raw = json['letters'];
    if (language is! String || raw is! Map || raw.length < 2) {
      throw const FormatException('A pack needs a language and 2 letters.');
    }
    final letters = <String, List<String>>{};
    final seen = <String>{};
    for (final MapEntry(:key, :value) in raw.entries) {
      final ids = [for (final id in value as List) id as String];
      if (ids.isEmpty) throw FormatException('Letter $key has no pictures.');
      for (final id in ids) {
        if (!seen.add(id)) throw FormatException('"$id" is under two letters.');
      }
      letters[key as String] = List.unmodifiable(ids);
    }
    return FirstSoundPack(language: language, letters: letters);
  }

  static String assetPath(String language) =>
      'assets/content/first_sound/$language.json';

  static Future<FirstSoundPack> load(
    String language, {
    AssetBundle? bundle,
  }) async {
    final text = await (bundle ?? rootBundle).loadString(assetPath(language));
    return FirstSoundPack.fromJson(jsonDecode(text) as Map<String, dynamic>);
  }

  final String language;

  /// Letter id (as in the letter sounds pack) to picture ids.
  final Map<String, List<String>> letters;

  String? letterOf(String pictureId) {
    for (final MapEntry(:key, :value) in letters.entries) {
      if (value.contains(pictureId)) return key;
    }
    return null;
  }
}

/// "First sound": a letter is said and shown; the child picks the picture
/// that starts with it. Other choices start with other letters.
PickMaker firstSoundMaker(
  FirstSoundPack pack,
  LetterSoundsPack letters,
  PictureCatalog catalog,
) {
  final letterById = {for (final l in letters.items) l.id: l};
  final ids = pack.letters.keys.where(letterById.containsKey).toList();
  return (band, random, previous) {
    final last = switch (previous?.prompt) {
      LetterPrompt(:final letter) => letter.id,
      _ => null,
    };
    final letterId = _pick(ids.where((id) => id != last).toList(), random);
    final letter = letterById[letterId]!;
    final target = catalog[_pick(pack.letters[letterId]!, random)];
    final pool = [
      for (final MapEntry(:key, :value) in pack.letters.entries)
        if (key != letterId)
          for (final id in value) catalog[id],
    ]..shuffle(random);
    final (choices, answer) = _mix(
      target,
      pool.take(pickChoicesFor(band) - 1),
      random,
    );
    return PickRound(
      prompt: LetterPrompt(letter, soundClip: letters.soundClip(letter)),
      choices: choices,
      answer: answer,
      skill: '${pack.language}.first_sound.$letterId',
    );
  };
}
