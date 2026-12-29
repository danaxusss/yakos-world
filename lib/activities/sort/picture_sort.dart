import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';

import '../../widgets/picture_art.dart' show picturePath;
import 'sort_it.dart' show SortOutcome;

export 'sort_it.dart' show SortOutcome;

Map<String, String> _words(Object? json, String what) {
  if (json is! Map || json['en'] is! String) {
    throw FormatException('$what needs words with at least English.');
  }
  return Map<String, String>.from(json);
}

/// How the lam of الـ sounds in the words of a basket: heard before a moon
/// letter (القمر), silent before a sun letter (الشمس).
enum Lam { heard, silent }

final _tashkeel = RegExp('[\u064B-\u0652\u0670]');

/// [word] without its tashkeel, as shown before it is sorted: the shadda and
/// sukun would give the answer away.
String withoutTashkeel(String word) => word.replaceAll(_tashkeel, '');

/// A basket things are sorted into, for example "the sea".
class SortBasket {
  const SortBasket({
    required this.id,
    required this.emoji,
    required this.color,
    required this.words,
    this.picture,
    this.lam,
  });

  factory SortBasket.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final emoji = json['emoji'];
    final color = json['color'];
    final picture = json['picture'];
    if (id is! String || id.isEmpty || emoji is! String || color is! String) {
      throw const FormatException(
        'A basket needs an id, an emoji and a colour.',
      );
    }
    return SortBasket(
      id: id,
      emoji: emoji,
      color: int.parse(color.replaceFirst('#', 'FF'), radix: 16),
      words: _words(json['words'], 'Basket $id'),
      picture: picture is String ? picture : null,
      lam: json['lam'] == null
          ? null
          : Lam.values.byName(json['lam'] as String),
    );
  }

  final String id;

  /// Shown if [picture] is missing.
  final String emoji;

  /// Asset path of the basket's picture; shown instead of [emoji] when set.
  final String? picture;

  /// Set in the sun and moon letters game only.
  final Lam? lam;

  /// ARGB colour of the basket.
  final int color;
  final Map<String, String> words;

  String word(String language) => words[language] ?? words['en']!;
}

/// A thing to sort: a picture (`assets/pictures/<group>/`) or an emoji.
class SortThing {
  const SortThing({
    required this.id,
    required this.basket,
    required this.words,
    this.picture,
    this.emoji,
  });

  factory SortThing.fromJson(Map<String, dynamic> json, String group) {
    final id = json['id'];
    final basket = json['basket'];
    final picture = json['picture'];
    final emoji = json['emoji'];
    if (id is! String || id.isEmpty || basket is! String) {
      throw const FormatException('A thing needs an id and a basket.');
    }
    if ((picture is String) == (emoji is String)) {
      throw FormatException('Thing $id needs a picture or an emoji.');
    }
    return SortThing(
      id: id,
      basket: basket,
      words: _words(json['words'], 'Thing $id'),
      // "zoo/lion" names a picture of another group.
      picture: switch (picture) {
        final String p when p.contains('/') => 'assets/pictures/$p.png',
        final String p => picturePath(group, p),
        _ => null,
      },
      emoji: emoji as String?,
    );
  }

  final String id;

  /// Id of the basket it belongs in.
  final String basket;
  final Map<String, String> words;

  /// Asset path of its picture, or null when it is drawn as [emoji].
  final String? picture;
  final String? emoji;

  String word(String language) => words[language] ?? words['en']!;
}

/// Content of a picture-sorting game ("Where do I live?"...). JSON, so new
/// sorting games need no new code.
class PictureSortPack {
  const PictureSortPack({
    required this.id,
    required this.baskets,
    required this.things,
    required this.thingAudio,
    required this.basketAudio,
    String? skill,
    this.reviewed = true,
  }) : skill = skill ?? 'zoo.$id';

  factory PictureSortPack.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    if (id is! String || id.isEmpty) {
      throw const FormatException('A pack needs an id.');
    }
    final group = (json['pictures'] as String?) ?? id;
    final baskets = [
      for (final b in json['baskets'] as List)
        SortBasket.fromJson(Map<String, dynamic>.from(b as Map)),
    ];
    final things = [
      for (final t in json['items'] as List)
        SortThing.fromJson(Map<String, dynamic>.from(t as Map), group),
    ];
    final basketIds = baskets.map((b) => b.id).toSet();
    if (baskets.length < 2 || basketIds.length != baskets.length) {
      throw const FormatException('A pack needs two or more unique baskets.');
    }
    if (things.map((t) => t.id).toSet().length != things.length) {
      throw const FormatException('Thing ids must be unique.');
    }
    for (final b in basketIds) {
      final count = things.where((t) => t.basket == b).length;
      if (count < 2) {
        throw FormatException('Basket $b needs at least two things.');
      }
    }
    for (final t in things) {
      if (!basketIds.contains(t.basket)) {
        throw FormatException('Thing ${t.id} goes in an unknown basket.');
      }
    }
    final review = json['review'];
    return PictureSortPack(
      id: id,
      baskets: baskets,
      things: things,
      thingAudio: (json['item_audio'] as String?) ?? id,
      basketAudio: (json['basket_audio'] as String?) ?? id,
      skill: json['skill'] as String?,
      reviewed: review is! String || !review.startsWith('pending'),
    );
  }

  static Future<PictureSortPack> load(
    String assetPath, {
    AssetBundle? bundle,
  }) => (bundle ?? rootBundle)
      .loadString(assetPath)
      .then(
        (t) => PictureSortPack.fromJson(jsonDecode(t) as Map<String, dynamic>),
      );

  final String id;
  final List<SortBasket> baskets;
  final List<SortThing> things;

  /// Clip folders of the things' and the baskets' names.
  final String thingAudio;
  final String basketAudio;

  /// Progress is recorded as `<skill>.<basket id>`.
  final String skill;

  /// Whether the things are written words (الشمس) as well as pictures.
  bool get showsWords => baskets.any((b) => b.lam != null);

  /// False while the content waits for a native-speaker review.
  final bool reviewed;

  SortBasket basket(String id) => baskets.firstWhere((b) => b.id == id);

  String thingClip(String language, SortThing thing) =>
      'assets/audio/$language/$thingAudio/${thing.id}.mp3';

  String basketClip(String language, SortBasket basket) =>
      'assets/audio/$language/$basketAudio/${basket.id}.mp3';
}

/// One round: a few baskets and the things to sort into them.
class PictureSortRound {
  PictureSortRound({required this.baskets, required this.things});

  final List<SortBasket> baskets;
  final List<SortThing> things;

  /// Ids of the things already in their basket.
  final Set<String> placed = {};

  /// Ids of the things that went to another basket first.
  final Set<String> missed = {};

  List<SortThing> get waiting =>
      things.where((t) => !placed.contains(t.id)).toList();
  bool get isDone => placed.length == things.length;

  List<SortThing> inBasket(SortBasket basket) => [
    for (final t in things)
      if (placed.contains(t.id) && t.basket == basket.id) t,
  ];
}

/// Game logic of the picture-sort template: a few rounds; each round picks
/// [basketCount] baskets and [thingCount] things, at least one per basket.
class PictureSortSession {
  PictureSortSession({
    required this.pack,
    this.totalRounds = 3,
    int basketCount = 2,
    int thingCount = 4,
    this.errorless = false,
    Random? random,
  }) : assert(totalRounds > 0),
       _random = random ?? Random(),
       basketCount = basketCount.clamp(2, pack.baskets.length),
       thingCount = max(thingCount, basketCount) {
    _current = _makeRound();
  }

  final PictureSortPack pack;
  final int totalRounds;
  final int basketCount;
  final int thingCount;

  /// Toddler mode: another basket is never a "try again"; Yako names the
  /// thing and shows its basket.
  final bool errorless;
  final Random _random;
  late PictureSortRound _current;

  /// Ids of the things of earlier rounds, dealt again only when a basket has
  /// nothing new left.
  final Set<String> _seen = {};
  int _roundIndex = 0;
  int _finished = 0;

  PictureSortRound get current => _current;
  int get roundIndex => _roundIndex;
  int get finishedRounds => _finished;
  bool get isFinished => _finished >= totalRounds;

  SortOutcome drop(SortThing thing, SortBasket basket) {
    final round = _current;
    if (isFinished ||
        round.placed.contains(thing.id) ||
        !round.things.contains(thing)) {
      return SortOutcome.ignored;
    }
    if (thing.basket == basket.id) {
      round.placed.add(thing.id);
      if (round.isDone) _finished++;
      return SortOutcome.sorted;
    }
    round.missed.add(thing.id);
    return errorless ? SortOutcome.explored : SortOutcome.tryAgain;
  }

  /// Starts the next round. Call once the current round is done.
  void next() {
    assert(_current.isDone, 'Sort everything first.');
    if (isFinished) return;
    _roundIndex++;
    _current = _makeRound();
  }

  PictureSortRound _makeRound() {
    final baskets = ([
      ...pack.baskets,
    ]..shuffle(_random)).take(basketCount).toList();
    final pools = {
      for (final b in baskets)
        b.id: _newLast(
          pack.things.where((t) => t.basket == b.id).toList()..shuffle(_random),
        ),
    };
    final things = <SortThing>[];
    // Deal one thing per basket in turn, so every basket gets some.
    var i = 0;
    while (things.length < thingCount &&
        pools.values.any((p) => p.isNotEmpty)) {
      final pool = pools[baskets[i % baskets.length].id]!;
      if (pool.isNotEmpty) things.add(pool.removeLast());
      i++;
    }
    things.shuffle(_random);
    _seen.addAll(things.map((t) => t.id));
    return PictureSortRound(baskets: baskets, things: things);
  }

  /// Things are dealt from the end, so the new ones go there.
  List<SortThing> _newLast(List<SortThing> pool) => [
    ...pool.where((t) => _seen.contains(t.id)),
    ...pool.where((t) => !_seen.contains(t.id)),
  ];
}
