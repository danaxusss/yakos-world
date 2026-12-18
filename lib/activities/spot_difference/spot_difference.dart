import 'dart:math';

import '../../profiles/age_band.dart';

/// Pictures from `assets/pictures/memory/` that a grid cell can show.
const List<String> spotPictures = [
  'bee',
  'boat',
  'cake',
  'car',
  'flower',
  'heart',
  'moon',
  'star',
  'sun',
  'tree',
];

/// Shapes painted with code. A shape cell can change colour.
enum SpotShape { circle, square, triangle, diamond }

/// Number of colours a painted shape can have (see the screen's palette).
const int spotColourCount = 6;

/// What one cell of a grid shows: a picture, or a painted shape in a
/// colour. An empty cell (a missing thing) is `null` in the grid.
class SpotItem {
  const SpotItem.picture(String this.picture) : shape = null, colour = 0;
  const SpotItem.shape(SpotShape this.shape, this.colour) : picture = null;

  final String? picture;
  final SpotShape? shape;

  /// Index into the palette; only used by shapes.
  final int colour;

  bool get isShape => shape != null;

  @override
  bool operator ==(Object other) =>
      other is SpotItem &&
      other.picture == picture &&
      other.shape == shape &&
      other.colour == colour;

  @override
  int get hashCode => Object.hash(picture, shape, colour);

  @override
  String toString() => picture ?? '${shape!.name}#$colour';
}

/// How one cell of the second grid differs from the first.
enum SpotChange { missing, colour, swapped }

/// One round: two grids of the same size that differ in a few cells.
class SpotRound {
  SpotRound({
    required this.columns,
    required this.first,
    required this.second,
    required this.changes,
  });

  final int columns;
  final List<SpotItem> first;
  final List<SpotItem?> second;

  /// The cells that differ, and how.
  final Map<int, SpotChange> changes;

  int get cells => first.length;
  int get rows => cells ~/ columns;
  Set<int> get differences => changes.keys.toSet();
}

/// Grid size and number of differences for a band and round (0-based).
/// Ages 4–6 find 1 to 3 things on a 3x3 grid, ages 6–8 3 to 5 on 4x4.
({int columns, int rows, int differences}) spotLevel(AgeBand band, int round) =>
    switch (band) {
      AgeBand.brightStars => (columns: 4, rows: 4, differences: 3 + round % 3),
      AgeBand.youngLearners => (
        columns: 3,
        rows: 3,
        differences: 1 + round % 3,
      ),
      // The game starts at 4–6, but younger bands get the gentlest grid.
      _ => (columns: 3, rows: 2, differences: 1),
    };

SpotItem _randomItem(Random random) {
  if (random.nextBool()) {
    return SpotItem.picture(spotPictures[random.nextInt(spotPictures.length)]);
  }
  return SpotItem.shape(
    SpotShape.values[random.nextInt(SpotShape.values.length)],
    random.nextInt(spotColourCount),
  );
}

/// Builds a round with a [columns] x [rows] grid and [differences] changed
/// cells. Every cell of the first grid shows something; in the second grid
/// a changed cell is empty (missing), a shape in another colour, or another
/// picture or shape (swapped). The same [random] seed gives the same round.
SpotRound generateSpotRound(
  Random random, {
  required int columns,
  required int rows,
  required int differences,
}) {
  final cells = columns * rows;
  assert(differences > 0 && differences <= cells);
  final first = [for (var i = 0; i < cells; i++) _randomItem(random)];
  final second = List<SpotItem?>.of(first);
  final order = List<int>.generate(cells, (i) => i)..shuffle(random);
  final changes = <int, SpotChange>{};
  for (final cell in order.take(differences)) {
    final item = first[cell];
    final kinds = [
      SpotChange.missing,
      SpotChange.swapped,
      if (item.isShape) SpotChange.colour,
    ];
    final change = kinds[random.nextInt(kinds.length)];
    changes[cell] = change;
    second[cell] = switch (change) {
      SpotChange.missing => null,
      SpotChange.colour => SpotItem.shape(
        item.shape!,
        (item.colour + 1 + random.nextInt(spotColourCount - 1)) %
            spotColourCount,
      ),
      SpotChange.swapped => _swap(item, random),
    };
  }
  return SpotRound(
    columns: columns,
    first: first,
    second: second,
    changes: changes,
  );
}

/// Another thing of the same kind: a different picture, or a different
/// shape in the same colour.
SpotItem _swap(SpotItem item, Random random) {
  if (item.isShape) {
    final others = SpotShape.values.where((s) => s != item.shape).toList();
    return SpotItem.shape(others[random.nextInt(others.length)], item.colour);
  }
  final others = spotPictures.where((p) => p != item.picture).toList();
  return SpotItem.picture(others[random.nextInt(others.length)]);
}

/// What a tap on a cell did.
enum SpotTap {
  /// A new difference: circle it in both grids.
  found,

  /// The last difference of the round.
  roundDone,

  /// Already circled, or the round is over.
  ignored,

  /// Not a difference: the cell wobbles softly.
  miss,
}

/// A few rounds of spot the difference. Endless: every round is generated
/// from [random], so a seeded Random gives the same rounds.
class SpotSession {
  SpotSession({required this.band, this.totalRounds = 3, Random? random})
    : _random = random ?? Random() {
    _round = _make();
  }

  final AgeBand band;
  final int totalRounds;
  final Random _random;

  late SpotRound _round;
  int _index = 0;
  final Set<int> _found = {};
  int misses = 0;

  SpotRound get round => _round;
  int get roundIndex => _index;
  Set<int> get found => Set.unmodifiable(_found);
  bool get isRoundOver => _found.length == _round.changes.length;
  int get finishedRounds => _index + (isRoundOver ? 1 : 0);
  bool get isFinished => isRoundOver && _index + 1 >= totalRounds;

  SpotRound _make() {
    final level = spotLevel(band, _index);
    return generateSpotRound(
      _random,
      columns: level.columns,
      rows: level.rows,
      differences: level.differences,
    );
  }

  /// A tap on [cell], in either grid.
  SpotTap tap(int cell) {
    if (isRoundOver || _found.contains(cell)) return SpotTap.ignored;
    if (!_round.changes.containsKey(cell)) {
      misses++;
      return SpotTap.miss;
    }
    _found.add(cell);
    return isRoundOver ? SpotTap.roundDone : SpotTap.found;
  }

  /// Starts the next round.
  void next() {
    if (!isRoundOver || isFinished) return;
    _index++;
    _found.clear();
    _round = _make();
  }
}
