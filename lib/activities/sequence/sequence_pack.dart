import 'dart:convert';

import 'package:flutter/services.dart';

/// One step of a sequence, with its name in each language.
class SequenceStep {
  const SequenceStep({
    required this.id,
    required this.picture,
    required this.words,
  });

  factory SequenceStep.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final words = json['words'];
    if (id is! String || id.isEmpty || words is! Map) {
      throw const FormatException('A step needs an id and words.');
    }
    return SequenceStep(
      id: id,
      picture: (json['picture'] as String?) ?? id,
      words: Map<String, String>.from(words),
    );
  }

  final String id;

  /// Picture key. Two steps may share a picture (for example the two
  /// prostrations of a rak'ah); either card is then right for either place.
  final String picture;
  final Map<String, String> words;

  String word(String language) => words[language] ?? words['en'] ?? id;
}

/// An ordered list of steps (wudu, salah, a daily routine, a story...).
/// Content is JSON so new sequences need no new code.
class SequencePack {
  const SequencePack({
    required this.id,
    required this.steps,
    this.reviewed = true,
  });

  factory SequencePack.fromJson(Map<String, dynamic> json) {
    final steps = [
      for (final s in json['steps'] as List)
        SequenceStep.fromJson(Map<String, dynamic>.from(s as Map)),
    ];
    if (steps.length < 2) {
      throw const FormatException('A sequence needs at least two steps.');
    }
    if (steps.map((s) => s.id).toSet().length != steps.length) {
      throw const FormatException('Step ids must be unique.');
    }
    return SequencePack(
      id: json['id'] as String,
      steps: steps,
      reviewed: !'${json['review'] ?? ''}'.startsWith('pending'),
    );
  }

  static Future<SequencePack> load(String assetPath, {AssetBundle? bundle}) =>
      (bundle ?? rootBundle)
          .loadString(assetPath)
          .then(
            (t) => SequencePack.fromJson(jsonDecode(t) as Map<String, dynamic>),
          );

  final String id;
  final List<SequenceStep> steps;

  /// False while the content waits for a qualified reviewer.
  final bool reviewed;

  String stepClip(String language, SequenceStep step) =>
      'assets/audio/$language/sequence/${id}_${step.id}.mp3';
}
