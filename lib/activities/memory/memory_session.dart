import 'dart:math';

import '../../profiles/age_band.dart';
import 'memory_pack.dart';

/// Pairs per age band: small boards for the youngest.
int pairsFor(AgeBand band) => switch (band) {
  AgeBand.littleExplorers => 2,
  AgeBand.curiousMinds => 3,
  AgeBand.youngLearners => 4,
  AgeBand.brightStars => 6,
};

class MemoryCard {
  MemoryCard(this.item);

  final MemoryItem item;
  bool faceUp = false;
  bool matched = false;
}

enum FlipOutcome {
  /// First card of a pair is now face up.
  first,

  /// Second card matches the first: both stay face up.
  match,

  /// Second card is different: both turn back after a moment. Not a failure.
  different,

  /// Card already face up, or two cards are waiting to turn back.
  ignored,
}

/// The rules of the memory game, free of UI.
class MemorySession {
  MemorySession({
    required List<MemoryItem> items,
    required int pairs,
    Random? random,
  }) : assert(pairs >= 1 && pairs <= items.length) {
    final rng = random ?? Random();
    final chosen = ([...items]..shuffle(rng)).take(pairs);
    cards = [
      for (final item in chosen) ...[MemoryCard(item), MemoryCard(item)],
    ]..shuffle(rng);
  }

  late final List<MemoryCard> cards;
  int? _open;
  bool _waiting = false;
  int flips = 0;

  bool get isFinished => cards.every((c) => c.matched);

  /// Two different cards are showing and must be turned back first.
  bool get isWaiting => _waiting;

  FlipOutcome flip(int index) {
    final card = cards[index];
    if (_waiting || card.faceUp || card.matched) return FlipOutcome.ignored;
    flips++;
    card.faceUp = true;
    final open = _open;
    if (open == null) {
      _open = index;
      return FlipOutcome.first;
    }
    _open = null;
    final other = cards[open];
    if (other.item.id == card.item.id) {
      other.matched = card.matched = true;
      return FlipOutcome.match;
    }
    _waiting = true;
    return FlipOutcome.different;
  }

  /// Turns the two different cards back over.
  void turnBack() {
    for (final c in cards) {
      if (!c.matched) c.faceUp = false;
    }
    _waiting = false;
  }
}
