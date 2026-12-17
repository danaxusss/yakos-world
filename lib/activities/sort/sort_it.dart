import 'dart:math';

import '../picture_choice/picture.dart';

/// How a round is sorted.
enum SortRule { color, shape }

/// One of the two baskets: everything with this colour, or this shape.
class Basket {
  const Basket.color(PictureColor this.color) : shape = null;
  const Basket.shape(PictureShape this.shape) : color = null;

  final PictureColor? color;
  final PictureShape? shape;

  SortRule get rule => color != null ? SortRule.color : SortRule.shape;

  bool accepts(Picture picture) =>
      color != null ? picture.color == color : picture.shape == shape;

  @override
  bool operator ==(Object other) =>
      other is Basket && other.color == color && other.shape == shape;

  @override
  int get hashCode => Object.hash(color, shape);
}

/// One thing to sort. [id] tells apart two things that look the same.
class SortItem {
  const SortItem(this.id, this.picture);

  final int id;
  final Picture picture;
}

enum SortOutcome {
  /// Dropped in its basket.
  sorted,

  /// Wrong basket: it hops back, with a gentle hint. Never a failure.
  tryAgain,

  /// Toddler mode: wrong basket, so Yako just names it. Still a good drop.
  explored,

  /// Already sorted, or the game is over.
  ignored,
}

/// One round: two baskets and the things to sort into them.
class SortRound {
  SortRound({required this.rule, required this.baskets, required this.items})
    : assert(baskets.length == 2);

  final SortRule rule;
  final List<Basket> baskets;
  final List<SortItem> items;

  /// Where each sorted item went, by item id.
  final Map<int, Basket> placed = {};
  final Set<int> missed = {};

  List<SortItem> get waiting =>
      items.where((i) => !placed.containsKey(i.id)).toList();
  bool get isDone => placed.length == items.length;

  Basket basketOf(SortItem item) =>
      baskets.firstWhere((b) => b.accepts(item.picture));
}

/// Game logic of "Sort it": a few rounds, alternating sorting by colour and
/// by shape. Each round has [itemCount] things, at least one per basket.
class SortSession {
  SortSession({
    this.totalRounds = 3,
    this.itemCount = 6,
    this.errorless = false,
    Random? random,
  }) : assert(totalRounds > 0),
       assert(itemCount >= 2),
       _random = random ?? Random() {
    _firstRule = SortRule.values[_random.nextInt(SortRule.values.length)];
    _current = _makeRound(0);
  }

  final int totalRounds;
  final int itemCount;
  final bool errorless;
  final Random _random;
  late final SortRule _firstRule;
  late SortRound _current;
  int _roundIndex = 0;
  int _finished = 0;

  SortRound get current => _current;
  int get roundIndex => _roundIndex;
  int get finishedRounds => _finished;
  bool get isFinished => _finished >= totalRounds;

  SortOutcome drop(SortItem item, Basket basket) {
    final round = _current;
    if (isFinished || round.placed.containsKey(item.id)) {
      return SortOutcome.ignored;
    }
    if (basket.accepts(item.picture)) {
      round.placed[item.id] = basket;
      if (round.isDone) _finished++;
      return SortOutcome.sorted;
    }
    round.missed.add(item.id);
    return errorless ? SortOutcome.explored : SortOutcome.tryAgain;
  }

  /// Starts the next round. Call once the current round is done.
  void next() {
    assert(_current.isDone, 'Sort everything first.');
    if (isFinished) return;
    _roundIndex++;
    _current = _makeRound(_roundIndex);
  }

  SortRound _makeRound(int index) {
    final rule = SortRule.values[(_firstRule.index + index) % 2];
    final List<Basket> baskets;
    switch (rule) {
      case SortRule.color:
        final colors = [...PictureColor.values]..shuffle(_random);
        baskets = [Basket.color(colors[0]), Basket.color(colors[1])];
      case SortRule.shape:
        final shapes = [...PictureShape.values]..shuffle(_random);
        baskets = [Basket.shape(shapes[0]), Basket.shape(shapes[1])];
    }
    final items = <SortItem>[];
    for (var i = 0; i < itemCount; i++) {
      // Alternate baskets so both get something, then shuffle.
      final basket = baskets[i % 2];
      final picture = switch (rule) {
        SortRule.color => Picture(
          shape:
              PictureShape.values[_random.nextInt(PictureShape.values.length)],
          color: basket.color!,
        ),
        SortRule.shape => Picture(
          shape: basket.shape!,
          color:
              PictureColor.values[_random.nextInt(PictureColor.values.length)],
        ),
      };
      items.add(SortItem(i, picture));
    }
    items.shuffle(_random);
    return SortRound(rule: rule, baskets: baskets, items: items);
  }
}
