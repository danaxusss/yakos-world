import 'dart:convert';

import 'package:flutter/services.dart';

/// One answer the child can pick: a picture key and its words.
class SceneChoiceOption {
  const SceneChoiceOption({
    required this.id,
    required this.picture,
    required this.words,
  });

  factory SceneChoiceOption.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final words = json['words'];
    if (id is! String || id.isEmpty || words is! Map) {
      throw const FormatException('A choice needs an id and words.');
    }
    return SceneChoiceOption(
      id: id,
      picture: (json['picture'] as String?) ?? id,
      words: Map<String, String>.from(words),
    );
  }

  final String id;

  /// Picture key, drawn by the activity (a face, an icon...).
  final String picture;
  final Map<String, String> words;

  String word(String language) => words[language] ?? words['en'] ?? id;
}

/// One question: a picture of Yako and/or a short spoken story, and the id
/// of the right choice.
class Scene {
  const Scene({
    required this.id,
    required this.answer,
    this.yako,
    this.icon,
    this.prompt = const {},
    this.reveal,
    this.character = 'yako',
  });

  factory Scene.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final answer = json['answer'];
    if (id is! String || id.isEmpty || answer is! String) {
      throw const FormatException('A scene needs an id and an answer.');
    }
    final prompt = json['prompt'];
    final scene = Scene(
      id: id,
      answer: answer,
      yako: json['yako'] as String?,
      icon: json['icon'] as String?,
      prompt: prompt is Map ? Map<String, String>.from(prompt) : const {},
      reveal: json['reveal'] as String?,
      character: (json['character'] as String?) ?? 'yako',
    );
    if (scene.yako == null && scene.icon == null) {
      throw FormatException('Scene $id needs a Yako picture or an icon.');
    }
    return scene;
  }

  final String id;

  /// Id of the right [SceneChoiceOption].
  final String answer;

  /// Picture of [character] shown while asking, for example
  /// `expression_sad`.
  final String? yako;

  /// Whose picture folder [yako] and [reveal] come from: `yako`, or a
  /// cousin (`fati`, `jasmine`, `jawhar`).
  final String character;

  /// Picture key of the scene when Yako is not shown (a story).
  final String? icon;

  /// The spoken story in each language. Empty: the activity's own question.
  final Map<String, String> prompt;

  /// Yako picture shown once the scene is solved.
  final String? reveal;

  /// A story the child listens to, rather than a picture to look at.
  bool get isStory => prompt.isNotEmpty;

  String? promptText(String language) => prompt[language] ?? prompt['en'];

  String? get yakoAsset =>
      yako == null ? null : 'assets/characters/$character/$yako.png';

  String? get revealAsset =>
      reveal == null ? yakoAsset : 'assets/characters/$character/$reveal.png';
}

/// Content of a "look or listen, then pick" activity (feelings, good
/// manners...). JSON, so new scenes need no new code.
class SceneChoicePack {
  const SceneChoicePack({
    required this.id,
    required this.choices,
    required this.scenes,
    this.reviewed = true,
  });

  factory SceneChoicePack.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    if (id is! String || id.isEmpty) {
      throw const FormatException('A pack needs an id.');
    }
    final choices = [
      for (final c in json['choices'] as List)
        SceneChoiceOption.fromJson(Map<String, dynamic>.from(c as Map)),
    ];
    final scenes = [
      for (final s in json['scenes'] as List)
        Scene.fromJson(Map<String, dynamic>.from(s as Map)),
    ];
    if (choices.length < 2) {
      throw const FormatException('A pack needs at least two choices.');
    }
    if (scenes.isEmpty) {
      throw const FormatException('A pack needs at least one scene.');
    }
    final ids = choices.map((c) => c.id).toSet();
    if (ids.length != choices.length) {
      throw const FormatException('Choice ids must be unique.');
    }
    if (scenes.map((s) => s.id).toSet().length != scenes.length) {
      throw const FormatException('Scene ids must be unique.');
    }
    for (final s in scenes) {
      if (!ids.contains(s.answer)) {
        throw FormatException('Scene ${s.id} answers an unknown choice.');
      }
    }
    final review = json['review'];
    return SceneChoicePack(
      id: id,
      choices: choices,
      scenes: scenes,
      reviewed: review is! String || !review.startsWith('pending'),
    );
  }

  static Future<SceneChoicePack> load(
    String assetPath, {
    AssetBundle? bundle,
  }) => (bundle ?? rootBundle)
      .loadString(assetPath)
      .then(
        (t) => SceneChoicePack.fromJson(jsonDecode(t) as Map<String, dynamic>),
      );

  final String id;
  final List<SceneChoiceOption> choices;
  final List<Scene> scenes;

  /// False while the content waits for a native-speaker review.
  final bool reviewed;

  SceneChoiceOption choice(String id) => choices.firstWhere((c) => c.id == id);

  String sceneClip(String language, Scene scene) =>
      'assets/audio/$language/$id/${scene.id}.mp3';

  String choiceClip(String language, SceneChoiceOption option) =>
      'assets/audio/$language/$id/choice_${option.id}.mp3';
}
