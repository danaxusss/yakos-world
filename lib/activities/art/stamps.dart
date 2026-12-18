import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';

/// One stamp in the box: an emoji placeholder or a picture.
class StampKind {
  const StampKind({
    required this.id,
    required this.words,
    this.emoji,
    this.picture,
    this.friend = false,
  });

  factory StampKind.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final words = json['words'];
    final emoji = json['emoji'];
    final picture = json['picture'];
    if (id is! String ||
        id.isEmpty ||
        words is! Map ||
        words['en'] is! String) {
      throw const FormatException('A stamp needs an id and words.');
    }
    if (emoji is! String && picture is! String) {
      throw FormatException('Stamp $id needs an emoji or a picture.');
    }
    return StampKind(
      id: id,
      words: Map<String, String>.from(words),
      emoji: emoji as String?,
      picture: picture as String?,
      friend: json['friend'] == true,
    );
  }

  final String id;

  /// Screen-reader label in each language.
  final Map<String, String> words;
  final String? emoji;

  /// Asset path; shown instead of [emoji] when set.
  final String? picture;

  /// A character or animal: giggles when stamped.
  final bool friend;

  String word(String language) => words[language] ?? words['en']!;
}

class StampPack {
  const StampPack(this.stamps);

  factory StampPack.fromJson(Map<String, dynamic> json) {
    final stamps = [
      for (final s in json['stamps'] as List)
        StampKind.fromJson(Map<String, dynamic>.from(s as Map)),
    ];
    if (stamps.length < 2) {
      throw const FormatException('A stamp box needs two or more stamps.');
    }
    if (stamps.map((s) => s.id).toSet().length != stamps.length) {
      throw const FormatException('Stamp ids must be unique.');
    }
    return StampPack(stamps);
  }

  static const String assetPath = 'assets/content/art/stamps.json';

  static Future<StampPack> load({AssetBundle? bundle}) async {
    final text = await (bundle ?? rootBundle).loadString(assetPath);
    return StampPack.fromJson(jsonDecode(text) as Map<String, dynamic>);
  }

  final List<StampKind> stamps;
}

/// A stamp on the picture. [at] is relative to the paper (0..1 both ways),
/// so the picture keeps its look when the screen turns.
class PlacedStamp {
  const PlacedStamp({
    required this.kind,
    required this.at,
    required this.size,
    required this.angle,
  });

  final StampKind kind;
  final Point<double> at;

  /// Width in logical pixels.
  final double size;

  /// A small playful tilt, in radians.
  final double angle;
}

/// The backgrounds a stamp picture can have.
enum StampBackground { meadow, sea, night }

/// The stamps of a picture, with undo. Clearing can be undone too, so a
/// small child never loses a picture by accident.
class StampScene {
  StampScene({this.maxStamps = 80, Random? random})
    : _random = random ?? Random();

  /// The oldest stamp makes room for a new one past this many.
  final int maxStamps;
  final Random _random;
  final List<PlacedStamp> _stamps = [];
  final List<List<PlacedStamp>> _undo = [];
  StampBackground background = StampBackground.meadow;

  List<PlacedStamp> get stamps => List.unmodifiable(_stamps);
  bool get isEmpty => _stamps.isEmpty;
  bool get canUndo => _undo.isNotEmpty;

  /// Puts [kind] at [at] (each coordinate clamped to 0..1), slightly turned.
  PlacedStamp stamp(StampKind kind, Point<double> at, {double size = 80}) {
    _undo.add(List.of(_stamps));
    final placed = PlacedStamp(
      kind: kind,
      at: Point(at.x.clamp(0.0, 1.0), at.y.clamp(0.0, 1.0)),
      size: size,
      angle: (_random.nextDouble() - 0.5) * 0.5,
    );
    _stamps.add(placed);
    if (_stamps.length > maxStamps) _stamps.removeAt(0);
    return placed;
  }

  void clear() {
    if (_stamps.isEmpty) return;
    _undo.add(List.of(_stamps));
    _stamps.clear();
  }

  void undo() {
    if (_undo.isEmpty) return;
    _stamps
      ..clear()
      ..addAll(_undo.removeLast());
  }

  /// The next background, round and round.
  StampBackground nextBackground() => background = StampBackground
      .values[(background.index + 1) % StampBackground.values.length];
}
