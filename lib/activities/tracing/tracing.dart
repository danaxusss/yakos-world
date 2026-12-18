import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';

import '../../profiles/age_band.dart';

/// One thing to trace: a letter or number drawn with one or more strokes.
///
/// Points are normalised to 0..1 (x right, y down), in stroke order.
class TraceItem {
  const TraceItem({
    required this.id,
    required this.glyph,
    required this.say,
    required this.strokes,
  });

  factory TraceItem.fromJson(Map<String, dynamic> json) {
    final strokes = [
      for (final s in json['strokes'] as List)
        [
          for (final p in s as List)
            Offset(
              ((p as List)[0] as num).toDouble(),
              (p[1] as num).toDouble(),
            ),
        ],
    ];
    if (strokes.isEmpty || strokes.any((s) => s.length < 2)) {
      throw const FormatException('Each stroke needs at least 2 points.');
    }
    for (final s in strokes) {
      for (final p in s) {
        if (p.dx < 0 || p.dx > 1 || p.dy < 0 || p.dy > 1) {
          throw const FormatException('Points must be within 0..1.');
        }
      }
    }
    return TraceItem(
      id: json['id'] as String,
      glyph: json['glyph'] as String,
      say: json['say'] as String,
      strokes: strokes,
    );
  }

  final String id;
  final String glyph;
  final String say;
  final List<List<Offset>> strokes;
}

/// A tracing pack: `assets/content/tracing/<name>.json`. Letter islands add
/// their own packs (e.g. `en.json`, `ar.json`) with the same shape.
class TracePack {
  const TracePack({required this.id, required this.items});

  factory TracePack.fromJson(Map<String, dynamic> json) => TracePack(
    id: json['id'] as String,
    items: [
      for (final i in json['items'] as List)
        TraceItem.fromJson(Map<String, dynamic>.from(i as Map)),
    ],
  );

  static Future<TracePack> load(String name, {AssetBundle? bundle}) async {
    final text = await (bundle ?? rootBundle).loadString(
      'assets/content/tracing/$name.json',
      cache: false,
    );
    return TracePack.fromJson(jsonDecode(text) as Map<String, dynamic>);
  }

  final String id;
  final List<TraceItem> items;
}

/// Indices of the items to play in one sitting: [rounds] items starting at
/// [firstUnmastered], wrapping to the start of the pack. `null` rounds plays
/// the whole pack in order. A negative [firstUnmastered] (all mastered)
/// starts from the first item for review.
List<int> pickTraceRound(int count, {int? rounds, int firstUnmastered = 0}) {
  if (count <= 0) return const [];
  if (rounds == null || rounds >= count) {
    return [for (var i = 0; i < count; i++) i];
  }
  final start = firstUnmastered < 0 ? 0 : firstUnmastered % count;
  return [for (var i = 0; i < max(rounds, 1); i++) (start + i) % count];
}

/// How close (fraction of the drawing box) a finger must stay to the path.
/// Wide for small hands, tighter for older children.
double toleranceFor(AgeBand band) => switch (band) {
  AgeBand.littleExplorers => 0.16,
  AgeBand.curiousMinds => 0.13,
  AgeBand.youngLearners => 0.10,
  AgeBand.brightStars => 0.08,
};

/// Follows the child's finger along one item, stroke by stroke. The finger
/// pulls a "bead" forward along the path while it stays near it; going off
/// the path simply stops the bead (no failure).
class TraceSession {
  TraceSession(this.item, {required this.tolerance});

  final TraceItem item;
  final double tolerance;

  int _stroke = 0;

  /// Index of the next point to reach in the current stroke.
  int _next = 1;
  bool _onPath = false;

  int get strokeIndex => _stroke;
  bool get isDone => _stroke >= item.strokes.length;

  List<Offset> get currentStroke =>
      item.strokes[min(_stroke, item.strokes.length - 1)];

  /// Points already traced in the current stroke (for drawing).
  List<Offset> get tracedPoints =>
      isDone ? const [] : currentStroke.sublist(0, _next);

  /// Where the child should put their finger now.
  Offset? get startPoint => isDone ? null : currentStroke[_next - 1];

  /// 0..1 progress over the whole item.
  double get progress {
    final total = item.strokes.fold<int>(0, (a, s) => a + s.length - 1);
    var done = 0;
    for (var i = 0; i < min(_stroke, item.strokes.length); i++) {
      done += item.strokes[i].length - 1;
    }
    if (!isDone) done += _next - 1;
    return total == 0 ? 1 : done / total;
  }

  /// Finger down at a normalised point. Starts tracing if near the bead.
  void down(Offset p) {
    if (isDone) return;
    _onPath = (p - startPoint!).distance <= tolerance * 1.5;
  }

  /// Finger moved. Returns true when a stroke was just completed.
  bool move(Offset p) {
    if (isDone || !_onPath) return false;
    final stroke = currentStroke;
    // Advance past every upcoming point the finger is close to, allowing a
    // short skip so fast fingers are not punished.
    var advanced = false;
    for (var look = _next; look < min(_next + 3, stroke.length); look++) {
      if ((p - stroke[look]).distance <= tolerance) {
        _next = look + 1;
        advanced = true;
      }
    }
    if (!advanced && _distanceToSegment(p) > tolerance * 1.8) {
      _onPath = false;
    }
    if (_next >= stroke.length) {
      _stroke++;
      _next = 1;
      _onPath = false;
      return true;
    }
    return false;
  }

  void up() => _onPath = false;

  double _distanceToSegment(Offset p) {
    final a = currentStroke[_next - 1];
    final b = currentStroke[min(_next, currentStroke.length - 1)];
    final ab = b - a;
    final len2 = ab.dx * ab.dx + ab.dy * ab.dy;
    if (len2 == 0) return (p - a).distance;
    final t = (((p - a).dx * ab.dx + (p - a).dy * ab.dy) / len2).clamp(
      0.0,
      1.0,
    );
    return (p - (a + ab * t)).distance;
  }
}

/// The box around every stroke point of [item], in normalised units.
Rect strokeBounds(TraceItem item) {
  var l = double.infinity, t = double.infinity;
  var r = -double.infinity, b = -double.infinity;
  for (final s in item.strokes) {
    for (final p in s) {
      l = min(l, p.dx);
      t = min(t, p.dy);
      r = max(r, p.dx);
      b = max(b, p.dy);
    }
  }
  return Rect.fromLTRB(l, t, r, b);
}

/// How to place a font glyph so it sits under the tracing strokes.
///
/// [ink] is the glyph's painted bounds and [strokes] the strokes' bounds in
/// the same units the result is used in. The glyph keeps its proportions:
/// it is scaled by the strokes' main dimension (height, unless the strokes
/// are much wider than tall) and centred on them. Returns the scale and the
/// offset to apply after scaling (`point * scale + offset`).
({double scale, Offset offset}) fitGlyphToStrokes(Rect ink, Rect strokes) {
  if (ink.isEmpty) return (scale: 1, offset: Offset.zero);
  final useHeight = strokes.height >= strokes.width * 0.5 || ink.width <= 0;
  final scale = useHeight
      ? strokes.height / ink.height
      : strokes.width / ink.width;
  final offset = strokes.center - ink.center * scale;
  return (scale: scale, offset: offset);
}
