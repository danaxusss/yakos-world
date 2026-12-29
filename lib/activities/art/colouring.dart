import 'dart:convert';
import 'dart:math';

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import '../../profiles/age_band.dart';
import 'svg_path.dart';

/// One part of a colouring page that fills with one tap. A region may be
/// made of several pieces (all the sun's rays are one region).
class ColouringRegion {
  const ColouringRegion(this.id, this.path);

  final int id;

  /// In page units: the page is [ColouringPage.size] units square.
  final Path path;
}

/// How much there is to colour on a page.
enum ColouringLevel {
  /// A few big shapes, for the youngest.
  simple,

  /// One picture with patterns and smaller parts.
  medium,

  /// A whole scene.
  detailed;

  /// The level a child of [band] sees first.
  static ColouringLevel forBand(AgeBand band) => switch (band) {
    AgeBand.littleExplorers || AgeBand.curiousMinds => simple,
    AgeBand.youngLearners => medium,
    AgeBand.brightStars => detailed,
  };
}

/// A line drawing split into regions. The ink is drawn over the regions,
/// which reach a little way under it.
class ColouringPage {
  ColouringPage({
    required this.id,
    required this.level,
    required this._ink,
    required this._regions,
  });

  factory ColouringPage.fromJson(Map<String, dynamic> json) => ColouringPage(
    id: json['id'] as String,
    level: ColouringLevel.values[(json['level'] as int) - 1],
    ink: json['ink'] as String,
    regions: List<String>.from(json['regions'] as List),
  );

  /// Width and height of a page, in page units.
  static const double size = 100;

  /// How far from a small part a tap still counts, in page units.
  static const double reach = 3;

  final String id;
  final ColouringLevel level;
  final String _ink;
  final List<String> _regions;

  // Paths are read when a page is first shown, not when the pack loads.
  late final Path ink = parseTracedPath(_ink);
  late final List<ColouringRegion> regions = [
    for (final (i, data) in _regions.indexed)
      ColouringRegion(i, parseTracedPath(data)),
  ];

  /// The region under [point] (in page units), the closest one within
  /// [reach] if the tap just missed, or null for the paper.
  ColouringRegion? regionAt(Offset point) {
    for (var r = 0.0; r <= reach; r += 1) {
      for (var i = 0; i < (r == 0 ? 1 : 8); i++) {
        final p = point + Offset.fromDirection(i * pi / 4, r);
        for (final region in regions.reversed) {
          if (region.path.contains(p)) return region;
        }
      }
    }
    return null;
  }
}

/// The colouring book.
class ColouringPack {
  const ColouringPack(this.pages);

  factory ColouringPack.fromJson(Map<String, dynamic> json) => ColouringPack([
    for (final page in json['pages'] as List)
      ColouringPage.fromJson(Map<String, dynamic>.from(page as Map)),
  ]);

  static const String assetPath = 'assets/content/colouring/pages.json';

  static Future<ColouringPack> load({AssetBundle? bundle}) async {
    // Not loadString: it reads a file this big in an isolate, which is slower
    // than decoding it here and never finishes in a widget test.
    final data = await (bundle ?? rootBundle).load(assetPath);
    final text = utf8.decode(Uint8List.sublistView(data));
    return ColouringPack.fromJson(jsonDecode(text) as Map<String, dynamic>);
  }

  final List<ColouringPage> pages;

  /// Every page, with the child's own level first, then the nearest levels.
  List<ColouringPage> pagesFor(AgeBand band) {
    final own = ColouringLevel.forBand(band).index;
    final levels = [...ColouringLevel.values]
      ..sort((a, b) => (a.index - own).abs().compareTo((b.index - own).abs()));
    return [
      for (final level in levels) ...pages.where((p) => p.level == level),
    ];
  }
}

/// What the child has coloured on one page. Nothing is wrong, and any part
/// can be coloured again.
class ColouringSession {
  ColouringSession(this.page);

  final ColouringPage page;
  final Map<int, Color> _fills = {};

  Map<int, Color> get fills => Map.unmodifiable(_fills);
  Color? fillOf(int regionId) => _fills[regionId];
  int get filledCount => _fills.length;

  /// Every part of a small page; most of a big one, so that hunting for the
  /// last tiny part is not a chore.
  int get neededCount {
    final n = page.regions.length;
    return n <= 10 ? n : 10 + (n - 10) ~/ 2;
  }

  bool get isComplete => _fills.length >= neededCount;

  /// Colours the region under [point]. Returns the region, or null if the
  /// tap was on the paper.
  ColouringRegion? tap(Offset point, Color color) {
    final region = page.regionAt(point);
    if (region != null) _fills[region.id] = color;
    return region;
  }

  void clear() => _fills.clear();
}
