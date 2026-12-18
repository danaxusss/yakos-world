import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';

import '../../profiles/age_band.dart';

/// Two things that belong together: [from] is dragged onto [to].
class MatchPair {
  const MatchPair({
    required this.id,
    required this.from,
    required this.to,
    required this.say,
    this.form,
    String? clip,
  }) : clip = clip ?? id;

  factory MatchPair.fromJson(Map<String, dynamic> json) {
    String field(String key) {
      final value = json[key];
      if (value is! String || value.isEmpty) {
        throw FormatException('Missing "$key".');
      }
      return value;
    }

    return MatchPair(
      id: field('id'),
      from: field('from'),
      to: field('to'),
      say: field('say'),
      form: json['form'] as String?,
      clip: json['clip'] as String?,
    );
  }

  final String id;
  final String from;
  final String to;

  /// Spoken when the pair is matched (the letter's name).
  final String say;

  /// Which board the pair belongs to, e.g. Arabic letter forms `initial`,
  /// `medial` or `final`. A board only mixes pairs of one form, so the same
  /// letter never appears twice on it. Null in packs with a single board.
  final String? form;

  /// Name of the recording of [say]: `letter_match/<clip>.mp3`. Defaults to
  /// [id]; the forms of one Arabic letter share their letter's name.
  final String clip;
}

/// A drag-to-match content pack, e.g. `assets/content/letter_match/ar.json`.
class MatchPack {
  const MatchPack({
    required this.id,
    required this.language,
    required this.pairs,
  });

  factory MatchPack.fromJson(Map<String, dynamic> json) {
    final pairs = [
      for (final p in json['pairs'] as List)
        MatchPair.fromJson(Map<String, dynamic>.from(p as Map)),
    ];
    if (pairs.length < 2) {
      throw const FormatException('A pack needs at least 2 pairs.');
    }
    if (pairs.map((p) => p.id).toSet().length != pairs.length) {
      throw const FormatException('Pair ids must be unique.');
    }
    return MatchPack(
      id: json['id'] as String,
      language: json['language'] as String,
      pairs: pairs,
    );
  }

  static Future<MatchPack> load(
    String folder,
    String language, {
    AssetBundle? bundle,
  }) async {
    // Small file: read it fresh rather than keep a cached copy.
    final text = await (bundle ?? rootBundle).loadString(
      'assets/content/$folder/$language.json',
      cache: false,
    );
    return MatchPack.fromJson(jsonDecode(text) as Map<String, dynamic>);
  }

  final String id;
  final String language;
  final List<MatchPair> pairs;

  /// The boards of the pack in content order, e.g. `[initial, medial,
  /// final]`; empty when the pack has a single board.
  List<String> get forms => [
    ...{
      for (final p in pairs)
        if (p.form != null) p.form!,
    },
  ];

  String skillId(MatchPair pair) => '$language.$id.${pair.id}';
}

/// Pairs on the board per age band.
int matchPairsFor(AgeBand band) => switch (band) {
  AgeBand.littleExplorers => 2,
  AgeBand.curiousMinds => 3,
  AgeBand.youngLearners => 4,
  AgeBand.brightStars => 4,
};

enum DropOutcome { matched, notThisOne, ignored }

/// The rules of the drag-to-match template, free of UI.
class MatchSession {
  MatchSession({
    required List<MatchPair> pairs,
    required int count,
    String? form,
    Random? random,
  }) {
    final rng = random ?? Random();
    final board = form == null
        ? pairs
        : [
            for (final p in pairs)
              if (p.form == form) p,
          ];
    final chosen = <MatchPair>[];
    for (final p in [...board]..shuffle(rng)) {
      if (chosen.length == count) break;
      // One card per letter, so a drop is never ambiguous.
      if (chosen.any((c) => c.from == p.from || c.to == p.to)) continue;
      chosen.add(p);
    }
    sources = [...chosen]..shuffle(rng);
    targets = [...chosen]..shuffle(rng);
    // Avoid every item sitting straight across from its match.
    if (count > 1 && _allAligned()) {
      targets = [...targets.skip(1), targets.first];
    }
  }

  late List<MatchPair> sources;
  late List<MatchPair> targets;
  final Set<String> matched = {};
  final Map<String, int> misses = {};

  bool _allAligned() {
    for (var i = 0; i < sources.length; i++) {
      if (sources[i].id != targets[i].id) return false;
    }
    return true;
  }

  bool get isFinished => matched.length == sources.length;

  DropOutcome drop(MatchPair source, MatchPair target) {
    if (matched.contains(source.id) || matched.contains(target.id)) {
      return DropOutcome.ignored;
    }
    if (source.id == target.id) {
      matched.add(source.id);
      return DropOutcome.matched;
    }
    misses[source.id] = (misses[source.id] ?? 0) + 1;
    return DropOutcome.notThisOne;
  }

  /// First try with no misses, for progress.
  bool firstTry(MatchPair pair) => (misses[pair.id] ?? 0) == 0;
}
