import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';

import '../../profiles/age_band.dart';

/// How many dots a picture has: fewer for younger children.
enum DotsLevel {
  /// Ages 3–4: 5–7 dots.
  easy,

  /// Ages 4–6: 8–10 dots.
  medium,

  /// Ages 6–8: 12–15 dots.
  hard;

  static DotsLevel forBand(AgeBand band) => switch (band) {
    AgeBand.littleExplorers || AgeBand.curiousMinds => easy,
    AgeBand.youngLearners => medium,
    AgeBand.brightStars => hard,
  };
}

/// One hidden picture: its dots for every [DotsLevel], in order. Points are
/// normalised to 0..1 (x to the right, y down). The last dot joins the
/// first, and the closed shape fills with [color].
class DotsPicture {
  const DotsPicture({
    required this.id,
    required this.color,
    required this.said,
    required this.levels,
  });

  factory DotsPicture.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final color = json['color'];
    final levels = json['levels'];
    if (id is! String || color is! String || levels is! Map) {
      throw const FormatException('A picture needs an id, color and levels.');
    }
    final hex = int.tryParse(color.replaceFirst('#', ''), radix: 16);
    if (hex == null || color.length != 7) {
      throw FormatException('Bad colour "$color" in "$id".');
    }
    final parsed = <DotsLevel, List<Offset>>{};
    for (final level in DotsLevel.values) {
      final points = levels[level.name];
      if (points is! List || points.length < 3) {
        throw FormatException('"$id" needs at least 3 ${level.name} dots.');
      }
      parsed[level] = [
        for (final p in points)
          if (p is List && p.length == 2)
            Offset((p[0] as num).toDouble(), (p[1] as num).toDouble())
          else
            throw FormatException('Bad point $p in "$id".'),
      ];
      for (final p in parsed[level]!) {
        if (p.dx < 0 || p.dx > 1 || p.dy < 0 || p.dy > 1) {
          throw FormatException('Point $p in "$id" is outside 0..1.');
        }
      }
    }
    return DotsPicture(
      id: id,
      color: Color(0xFF000000 | hex),
      said: Map<String, String>.from(json['said'] as Map? ?? const {}),
      levels: parsed,
    );
  }

  final String id;
  final Color color;

  /// What is said once the picture is drawn, per language ("A camel!").
  final Map<String, String> said;
  final Map<DotsLevel, List<Offset>> levels;

  List<Offset> dots(DotsLevel level) => levels[level]!;
  String saidIn(String language) => said[language] ?? said['en'] ?? id;
  String clip(String language) => 'assets/audio/$language/connect_dots/$id.mp3';
}

/// The hidden pictures of "Connect the dots".
class DotsPack {
  const DotsPack(this.pictures);

  factory DotsPack.fromJson(Map<String, dynamic> json) {
    final pictures = [
      for (final p in json['pictures'] as List)
        DotsPicture.fromJson(Map<String, dynamic>.from(p as Map)),
    ];
    if (pictures.isEmpty) throw const FormatException('No pictures.');
    if (pictures.map((p) => p.id).toSet().length != pictures.length) {
      throw const FormatException('Picture ids must be unique.');
    }
    return DotsPack(pictures);
  }

  static const String assetPath = 'assets/content/connect_dots/pictures.json';

  static Future<DotsPack> load({AssetBundle? bundle}) async {
    final text = await (bundle ?? rootBundle).loadString(assetPath);
    return DotsPack.fromJson(jsonDecode(text) as Map<String, dynamic>);
  }

  final List<DotsPicture> pictures;
}

enum DotOutcome {
  /// The right dot: a new line is drawn.
  joined,

  /// The last dot: the shape closes and fills with colour.
  finished,

  /// Not the next dot. It only wobbles; never a failure.
  notYet,

  /// The picture is done, or there is no such dot.
  ignored,
}

/// Game logic of "Connect the dots": tap the dots 1, 2, 3… in order to
/// draw a hidden picture. Several pictures make one game.
class DotsSession {
  DotsSession({
    required this.pack,
    required AgeBand band,
    this.totalRounds = 3,
    Random? random,
  }) : assert(totalRounds > 0),
       level = DotsLevel.forBand(band),
       _random = random ?? Random() {
    _order = [...pack.pictures]..shuffle(_random);
  }

  final DotsPack pack;
  final DotsLevel level;
  final int totalRounds;
  final Random _random;
  late final List<DotsPicture> _order;
  int _roundIndex = 0;
  int _finished = 0;

  /// How many dots are joined so far; the next dot to tap is this index.
  int _joined = 0;
  int _misses = 0;

  int get roundIndex => _roundIndex;
  int get finishedRounds => _finished;
  bool get isFinished => _finished >= totalRounds;

  DotsPicture get picture => _order[_roundIndex % _order.length];
  List<Offset> get dots => picture.dots(level);

  /// Dots joined so far (the first [joined] dots have been tapped).
  int get joined => _joined;

  /// Index of the dot to tap next, or null once the picture is drawn.
  int? get nextDot => isDrawn ? null : _joined;

  bool get isDrawn => _joined >= dots.length;
  bool get firstTry => _misses == 0;

  DotOutcome tap(int dot) {
    if (isDrawn || dot < 0 || dot >= dots.length) return DotOutcome.ignored;
    if (dot != _joined) {
      _misses++;
      return DotOutcome.notYet;
    }
    _joined++;
    if (isDrawn) {
      _finished++;
      return DotOutcome.finished;
    }
    return DotOutcome.joined;
  }

  /// Which dot a touch at [point] (normalised, like the dots) means, or
  /// null if it is further than [radius] from every dot. The next dot wins
  /// whenever it is in reach, so near misses still count.
  int? dotAt(Offset point, double radius) {
    final next = nextDot;
    if (next != null && (dots[next] - point).distance <= radius) return next;
    int? best;
    var bestDistance = radius;
    for (var i = 0; i < dots.length; i++) {
      final d = (dots[i] - point).distance;
      if (d <= bestDistance) {
        best = i;
        bestDistance = d;
      }
    }
    return best;
  }

  /// Moves on to the next picture. Call once this one is drawn.
  void next() {
    assert(isDrawn, 'Join every dot first.');
    if (isFinished) return;
    _roundIndex++;
    _joined = 0;
    _misses = 0;
  }
}
