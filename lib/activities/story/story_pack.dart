import 'dart:convert';

import 'package:flutter/services.dart';

/// The illustrated background of a page's scene
/// (`assets/pictures/scenes/<scene>.jpg`).
String storyScenePicture(String scene) => 'assets/pictures/scenes/$scene.jpg';

/// Characters who can appear in a story, by their folder in
/// `assets/characters/`.
const Set<String> storyCharacters = {'yako', 'fati', 'jasmine', 'jawhar'};

/// Asset path of a character picture, for example
/// `assets/characters/fati/pose_waving.png`.
String characterAsset(String who, String picture) =>
    'assets/characters/$who/$picture.png';

/// A picture reference in a story pack: `obj:<key>` is a painted story
/// object (see `story_objects.dart`); anything else is a PNG under
/// `assets/`, for example `characters/fati/values_giving_apple`.
class StoryPicture {
  const StoryPicture(this.ref);

  final String ref;

  static const String _object = 'obj:';

  bool get isObject => ref.startsWith(_object);

  /// The painted object's key, or null for a PNG.
  String? get objectKey => isObject ? ref.substring(_object.length) : null;

  /// The PNG's asset path, or null for a painted object.
  String? get asset => isObject ? null : 'assets/$ref.png';
}

/// One character on a page: who, the picture shown, and the picture they
/// switch to (with a bounce) when tapped.
class StoryCharacter {
  const StoryCharacter({
    required this.who,
    required this.picture,
    required this.tap,
  });

  factory StoryCharacter.fromJson(Map<String, dynamic> json) {
    final who = json['who'];
    final picture = json['picture'];
    if (who is! String || !storyCharacters.contains(who)) {
      throw FormatException('Unknown story character: $who');
    }
    if (picture is! String || picture.isEmpty) {
      throw FormatException('$who needs a picture.');
    }
    final tap = json['tap'];
    return StoryCharacter(
      who: who,
      picture: picture,
      tap: tap is String && tap.isNotEmpty ? tap : picture,
    );
  }

  final String who;
  final String picture;
  final String tap;
}

/// One picture the child can choose on a "What should ... do?" page.
class StoryOption {
  const StoryOption({
    required this.id,
    required this.picture,
    required this.label,
    this.kind = false,
    this.then = const {},
  });

  factory StoryOption.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final picture = json['picture'];
    final label = json['label'];
    if (id is! String || picture is! String || label is! String) {
      throw const FormatException('A choice needs an id, picture and label.');
    }
    final then = json['then'];
    return StoryOption(
      id: id,
      picture: StoryPicture(picture),
      label: label,
      kind: json['kind'] == true,
      then: then is Map ? Map<String, String>.from(then) : const {},
    );
  }

  final String id;
  final StoryPicture picture;

  /// ARB key of the choice's name (for screen readers).
  final String label;

  /// The kind (or simply fine) choice.
  final bool kind;

  /// Pictures the page's characters switch to once this is chosen, by who.
  final Map<String, String> then;
}

enum StoryInteractionType { tap, choose, count }

/// What the child does on a page, so they are doing, not just watching.
class StoryInteraction {
  const StoryInteraction._({
    required this.type,
    this.options = const [],
    this.objects = const [],
    this.little,
    this.praise = 'storyKindPraise',
  });

  /// Tap a character to make them react.
  const StoryInteraction.tap() : this._(type: StoryInteractionType.tap);

  factory StoryInteraction.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const StoryInteraction.tap();
    switch (json['type']) {
      case 'tap' || null:
        return const StoryInteraction.tap();
      case 'choose':
        final options = [
          for (final o in json['options'] as List? ?? const [])
            StoryOption.fromJson(Map<String, dynamic>.from(o as Map)),
        ];
        if (options.length < 2 || options.length > 3) {
          throw const FormatException('A choice needs 2 or 3 pictures.');
        }
        if (!options.any((o) => o.kind)) {
          throw const FormatException('A choice needs a kind picture.');
        }
        if (options.map((o) => o.id).toSet().length != options.length) {
          throw const FormatException('Choice ids must be unique.');
        }
        final praise = json['praise'];
        return StoryInteraction._(
          type: StoryInteractionType.choose,
          options: options,
          praise: praise is String ? praise : 'storyKindPraise',
        );
      case 'count':
        final objects = [
          for (final o in json['objects'] as List? ?? const [])
            StoryPicture(o as String),
        ];
        if (objects.isEmpty || objects.length > 6) {
          throw const FormatException('Count 1 to 6 objects.');
        }
        final little = json['little'];
        if (little != null &&
            (little is! int || little < 1 || little > objects.length)) {
          throw const FormatException('"little" must fit the objects.');
        }
        return StoryInteraction._(
          type: StoryInteractionType.count,
          objects: objects,
          little: little as int?,
        );
      default:
        throw FormatException('Unknown interaction: ${json['type']}');
    }
  }

  final StoryInteractionType type;
  final List<StoryOption> options;
  final List<StoryPicture> objects;

  /// How many objects the youngest children count (all when null).
  final int? little;

  /// ARB key said after a kind choice.
  final String praise;
}

/// One page: a scene, one or more characters, one narrated line and a small
/// interaction.
class StoryPage {
  const StoryPage({
    required this.id,
    required this.scene,
    required this.line,
    required this.characters,
    this.interaction = const StoryInteraction.tap(),
  });

  factory StoryPage.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final line = json['line'];
    if (id is! String || line is! String) {
      throw const FormatException('A page needs an id and a line.');
    }
    final characters = [
      for (final c in json['characters'] as List? ?? const [])
        StoryCharacter.fromJson(Map<String, dynamic>.from(c as Map)),
    ];
    if (characters.isEmpty || characters.length > 3) {
      throw FormatException('Page $id needs 1 to 3 characters.');
    }
    final who = characters.map((c) => c.who).toSet();
    if (who.length != characters.length) {
      throw FormatException('Page $id shows a character twice.');
    }
    final interaction = StoryInteraction.fromJson(
      json['interaction'] == null
          ? null
          : Map<String, dynamic>.from(json['interaction'] as Map),
    );
    for (final option in interaction.options) {
      if (!who.containsAll(option.then.keys)) {
        throw FormatException('Page $id: ${option.id} names someone absent.');
      }
    }
    return StoryPage(
      id: id,
      scene: (json['scene'] as String?) ?? 'garden',
      line: line,
      characters: characters,
      interaction: interaction,
    );
  }

  final String id;

  /// Background key (see `storyScenes`).
  final String scene;

  /// ARB key of the narrated line; its clip is `ui/<line>.mp3`.
  final String line;
  final List<StoryCharacter> characters;
  final StoryInteraction interaction;
}

/// A picture story: a JSON content pack in `assets/content/stories/`.
class Story {
  const Story({
    required this.id,
    required this.titleKey,
    required this.cousin,
    required this.pages,
    this.reviewed = true,
  });

  factory Story.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final titleKey = json['titleKey'];
    final cousin = json['cousin'];
    if (id is! String || titleKey is! String || cousin is! String) {
      throw const FormatException('A story needs an id, title and cousin.');
    }
    if (!storyCharacters.contains(cousin)) {
      throw FormatException('Unknown cousin: $cousin');
    }
    final pages = [
      for (final p in json['pages'] as List? ?? const [])
        StoryPage.fromJson(Map<String, dynamic>.from(p as Map)),
    ];
    if (pages.isEmpty) {
      throw FormatException('Story $id has no pages.');
    }
    if (pages.map((p) => p.id).toSet().length != pages.length) {
      throw FormatException('Story $id: page ids must be unique.');
    }
    final review = json['review'];
    return Story(
      id: id,
      titleKey: titleKey,
      cousin: cousin,
      pages: pages,
      reviewed: review is! String || !review.startsWith('pending'),
    );
  }

  static String assetPathOf(String id) => 'assets/content/stories/$id.json';

  static Future<Story> load(String id, {AssetBundle? bundle}) =>
      (bundle ?? rootBundle)
          .loadString(assetPathOf(id))
          .then((t) => Story.fromJson(jsonDecode(t) as Map<String, dynamic>));

  final String id;

  /// ARB key of the title.
  final String titleKey;

  /// The cousin on the story's card.
  final String cousin;
  final List<StoryPage> pages;

  /// False while the texts wait for a native-speaker review.
  final bool reviewed;

  /// Every ARB key the story says or shows.
  Set<String> get messageKeys => {
    titleKey,
    for (final page in pages) ...[
      page.line,
      if (page.interaction.type == StoryInteractionType.choose)
        page.interaction.praise,
      for (final option in page.interaction.options) option.label,
    ],
  };

  /// Every PNG the story shows.
  Set<String> get assets => {
    characterAsset(cousin, 'app_avatar'),
    for (final page in pages) ...[
      for (final c in page.characters) ...[
        characterAsset(c.who, c.picture),
        characterAsset(c.who, c.tap),
      ],
      for (final option in page.interaction.options) ...[
        ?option.picture.asset,
        for (final MapEntry(:key, :value) in option.then.entries)
          characterAsset(key, value),
      ],
      for (final object in page.interaction.objects) ?object.asset,
      storyScenePicture(page.scene),
    ],
  };

  /// Every painted object the story shows.
  Set<String> get objectKeys => {
    for (final page in pages) ...[
      for (final option in page.interaction.options) ?option.picture.objectKey,
      for (final object in page.interaction.objects) ?object.objectKey,
    ],
  };
}
