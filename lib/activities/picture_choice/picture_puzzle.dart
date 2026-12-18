import 'dart:math';

import '../../widgets/prop_picture.dart';
import 'picture.dart';

/// One round of a picture puzzle: an optional row of pictures with a gap
/// (`null`), and the pictures the child chooses from.
class PicturePuzzle {
  PicturePuzzle({
    this.prompt = const [],
    required this.choices,
    required this.answer,
    required this.skill,
    this.variant = '',
  }) : assert(answer >= 0 && answer < choices.length);

  final List<Picture?> prompt;
  final List<Picture> choices;

  /// Index of the right picture in [choices].
  final int answer;

  /// Progress skill id, e.g. `logic.pattern.ab`.
  final String skill;

  /// Which question to ask, when a game has several (e.g. `biggest`).
  final String variant;
}

T _pick<T>(List<T> list, Random random) => list[random.nextInt(list.length)];

List<T> _distinct<T>(List<T> list, int n, Random random) =>
    ([...list]..shuffle(random)).take(n).toList();

/// Shuffles [right] in among [others] and returns the puzzle choices.
(List<Picture>, int) _mix(Picture right, List<Picture> others, Random random) {
  final choices = [right, ...others]..shuffle(random);
  return (choices, choices.indexOf(right));
}

/// Pattern units per level: AB by colour; AB, AAB or ABB by shape; then
/// ABC or AABB with shape and colour.
const Map<int, List<String>> patternUnits = {
  1: ['ab'],
  2: ['ab', 'aab', 'abb'],
  3: ['abc', 'aabb'],
};

/// "What comes next?": a repeating pattern with the next one missing.
/// Level 1–3 gives 2, 3 or 4 choices.
PicturePuzzle patternPuzzle(int level, Random random) {
  final unitName = _pick(patternUnits[level]!, random);
  final letters = unitName.split('').toSet().toList();
  late final List<Picture> elements;
  switch (level) {
    case 1:
      final shape = _pick(PictureShape.values, random);
      elements = [
        for (final c in _distinct(PictureColor.values, letters.length, random))
          Picture(shape: shape, color: c),
      ];
    case 2:
      final color = _pick(PictureColor.values, random);
      elements = [
        for (final s in _distinct(PictureShape.values, letters.length, random))
          Picture(shape: s, color: color),
      ];
    default:
      final shapes = _distinct(PictureShape.values, letters.length, random);
      final colors = _distinct(PictureColor.values, letters.length, random);
      elements = [
        for (var i = 0; i < letters.length; i++)
          Picture(shape: shapes[i], color: colors[i]),
      ];
  }
  final unit = [
    for (final l in unitName.split('')) elements[letters.indexOf(l)],
  ];
  final u = unit.length;
  // Two full repeats at least (capped to fit the screen), then the gap.
  final shown = min(2 * u + random.nextInt(u), 7);
  final right = unit[shown % u];
  final choiceCount = level + 1;
  final others = <Picture>[
    for (final e in elements)
      if (e != right) e,
  ];
  // Fill with pictures that are not in the pattern at all.
  while (others.length < choiceCount - 1) {
    final extra = Picture(
      shape: level == 1 ? right.shape : _pick(PictureShape.values, random),
      color: level == 2 ? right.color : _pick(PictureColor.values, random),
    );
    if (extra != right && !others.contains(extra)) others.add(extra);
  }
  others.shuffle(random);
  final (choices, answer) = _mix(
    right,
    others.take(choiceCount - 1).toList(),
    random,
  );
  return PicturePuzzle(
    prompt: [for (var i = 0; i < shown; i++) unit[i % u], null],
    choices: choices,
    answer: answer,
    skill: 'logic.pattern.$unitName',
  );
}

/// "Which one is different?": level 1 differs by colour (3 pictures),
/// level 2 by shape (4), level 3 by shape among mixed colours (4).
PicturePuzzle oddOneOutPuzzle(int level, Random random) {
  final n = level == 1 ? 3 : 4;
  final shapes = _distinct(PictureShape.values, 2, random);
  final colors = _distinct(PictureColor.values, 4, random);
  late final List<Picture> same;
  late final Picture odd;
  late final String kind;
  switch (level) {
    case 1:
      kind = 'colour';
      same = List.filled(n - 1, Picture(shape: shapes[0], color: colors[0]));
      odd = Picture(shape: shapes[0], color: colors[1]);
    case 2:
      kind = 'shape';
      same = List.filled(n - 1, Picture(shape: shapes[0], color: colors[0]));
      odd = Picture(shape: shapes[1], color: colors[0]);
    default:
      kind = 'shape_mixed';
      same = [
        for (var i = 0; i < n - 1; i++)
          Picture(shape: shapes[0], color: colors[i]),
      ];
      odd = Picture(shape: shapes[1], color: colors[n - 1]);
  }
  // Identical pictures are fine here; they are told apart by position.
  final choices = [...same, odd]..shuffle(random);
  return PicturePuzzle(
    choices: choices,
    answer: choices.indexOf(odd),
    skill: 'logic.odd_one_out.$kind',
  );
}

/// "Tap the biggest / smallest": 2, 3 or 4 sizes of the same picture.
PicturePuzzle sizePuzzle(int level, Random random) {
  const sizes = {
    1: [0.45, 1.0],
    2: [0.4, 0.7, 1.0],
    3: [0.4, 0.6, 0.8, 1.0],
  };
  final shape = _pick(PictureShape.values, random);
  final color = _pick(PictureColor.values, random);
  final pictures = [
    for (final s in sizes[level]!)
      Picture(shape: shape, color: color, scale: s),
  ];
  final biggest = level == 1 || random.nextBool();
  final right = biggest ? pictures.last : pictures.first;
  final choices = [...pictures]..shuffle(random);
  final variant = biggest ? 'biggest' : 'smallest';
  return PicturePuzzle(
    choices: choices,
    answer: choices.indexOf(right),
    skill: 'logic.size.$variant',
    variant: variant,
  );
}

/// "Which has more / fewer?": two groups of starfish. Level 1 asks for more
/// with a clear gap (1–4); level 2 up to 6; level 3 up to 10.
PicturePuzzle comparePuzzle(int level, Random random) {
  final maxCount = switch (level) {
    1 => 4,
    2 => 6,
    _ => 10,
  };
  final minGap = level == 1 ? 2 : 1;
  int a;
  int b;
  do {
    a = 1 + random.nextInt(maxCount);
    b = 1 + random.nextInt(maxCount);
  } while ((a - b).abs() < minGap);
  final color = _pick(PictureColor.values, random);
  final more = level == 1 || random.nextBool();
  final groups = [
    // Both groups share one star size, so size gives no hint.
    for (final n in [a, b])
      Picture(
        shape: PictureShape.star,
        color: color,
        count: n,
        slots: max(a, b),
        art: propPath('starfish'),
      ),
  ];
  final right = (a > b) == more ? groups[0] : groups[1];
  final variant = more ? 'more' : 'fewer';
  return PicturePuzzle(
    choices: groups,
    answer: groups.indexOf(right),
    skill: 'math.compare.$variant',
    variant: variant,
  );
}

/// "Find the triangle": level 1 has 2 shapes of one colour; level 2 has 3
/// shapes in mixed colours; level 3 has 4 shapes in mixed colours and sizes,
/// so the child learns a shape stays the same whatever its colour or size.
PicturePuzzle shapeHuntPuzzle(int level, Random random) {
  final n = level + 1;
  final shapes = _distinct(PictureShape.values, n, random);
  final colors = _distinct(PictureColor.values, n, random);
  const scales = [1.0, 0.6, 0.8, 0.7];
  final choices = [
    for (var i = 0; i < n; i++)
      Picture(
        shape: shapes[i],
        color: level == 1 ? colors[0] : colors[i],
        scale: level == 3 ? scales[i] : 1,
      ),
  ]..shuffle(random);
  final target = shapes[0];
  return PicturePuzzle(
    choices: choices,
    answer: choices.indexWhere((c) => c.shape == target),
    skill: 'math.shape.${target.name}',
    variant: target.name,
  );
}
