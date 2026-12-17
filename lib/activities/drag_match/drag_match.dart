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
  });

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
    );
  }

  final String id;
  final String from;
  final String to;

  /// Spoken when the pair is matched (the letter's name).
  final String say;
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
    Random? random,
  }) {
    final rng = random ?? Random();
    final chosen = ([...pairs]..shuffle(rng)).take(count).toList();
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
