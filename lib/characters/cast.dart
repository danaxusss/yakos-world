import 'cousins.dart';
import 'friends.dart';

/// Everyone a child can choose as the main character.
enum GameCharacter {
  yako(girl: false),
  fati(girl: true, cousin: Cousin.fati),
  jasmine(girl: true, cousin: Cousin.jasmine),
  jawhar(girl: false, cousin: Cousin.jawhar),
  lyna(girl: true, cousin: Cousin.lyna),
  kiki(girl: false, friend: Friend.kiki),
  jamal(girl: false, friend: Friend.jamal),
  qonfod(girl: false, friend: Friend.qonfod),
  bip(girl: false, friend: Friend.bip),
  bellarej(girl: false, friend: Friend.bellarej),
  mimi(girl: true, friend: Friend.mimi),
  tala(girl: true, friend: Friend.tala),
  salma(girl: true, friend: Friend.salma);

  const GameCharacter({required this.girl, this.cousin, this.friend});

  /// Whether sentences about this character use the feminine.
  final bool girl;

  /// Set for Yako's cousins.
  final Cousin? cousin;

  /// Set for the animal and robot friends, who only have a few poses.
  final Friend? friend;

  bool get isFriend => friend != null;

  /// The character with this [name], or null.
  static GameCharacter? byName(String? name) {
    for (final c in values) {
      if (c.name == name) return c;
    }
    return null;
  }

  /// Clip of this character's name in `assets/audio/<lang>/ui/`.
  String get nameClip =>
      friend?.nameKey ??
      'storyName${name[0].toUpperCase()}${name.substring(1)}';

  /// This character's own picture for the menus.
  String get portrait =>
      friend?.asset(FriendPose.standing) ??
      cousin?.avatar ??
      'assets/characters/yako/app_avatar.png';

  /// This character's own whole-body picture, saying hello.
  String get wavingPicture =>
      friend?.asset(FriendPose.waving) ??
      'assets/characters/$name/pose_waving.png';

  /// Whether this character's folder has [picture]. Always false for a friend.
  bool has(String picture) => switch (this) {
    yako => yakoPictures.contains(picture),
    _ =>
      cousin != null &&
          (cousinPoses.contains(picture) ||
              cousin!.valuesPictures.contains(picture)),
  };
}

/// Who plays whom. The child's main character ([hero]) takes Yako's place
/// everywhere, and Yako takes the place the hero left.
///
/// Screens never ask for this: they keep naming the usual characters, and
/// `CastScope` swaps the pictures and the texts, `CastVoice` the clips.
class Cast {
  const Cast(this.hero, {this.inStory = false});

  /// Yako in the lead, as the games are written.
  static const Cast standard = Cast(GameCharacter.yako);

  final GameCharacter hero;

  /// In a story every character must stay the same person from page to page,
  /// so pictures without a real match use a plain pose. Elsewhere such a
  /// picture (washing hands, making du'a...) stays as it is, because what it
  /// shows matters more than who does it.
  final bool inStory;

  bool get isStandard => hero == GameCharacter.yako;

  /// Who is seen in [role]'s place.
  GameCharacter playing(GameCharacter role) {
    if (role == GameCharacter.yako) return hero;
    if (role == hero) return GameCharacter.yako;
    return role;
  }

  /// The cast inside one game. A few games only work with the usual one:
  /// friends have no faces for the feelings game and do not pray, and
  /// "Feed the camel" needs its camel.
  Cast forActivity(String activityId, {required bool noor}) {
    if (hero.isFriend && (noor || activityId == 'values_feelings')) {
      return standard;
    }
    // The stamps are everyone's own portraits.
    if (activityId == 'stamps' ||
        hero == GameCharacter.jamal && activityId == 'feed_camel') {
      return standard;
    }
    return activityId.startsWith('story_') ? Cast(hero, inStory: true) : this;
  }

  static final RegExp _own = RegExp(
    r'^assets/characters/(yako|fati|jasmine|jawhar|lyna)/(\w+)\.png$',
  );
  static final RegExp _friend = RegExp(
    r'^assets/characters/friends/([a-z]+)_(\w+)\.png$',
  );

  /// The picture to show where a screen asked for [asset].
  String picture(String asset) {
    if (isStandard) return asset;
    final friend = _friend.firstMatch(asset);
    if (friend != null) {
      if (friend[1] != hero.name) return asset;
      return 'assets/characters/yako/${_yakoForFriend[friend[2]] ?? 'turnaround_front'}.png';
    }
    final own = _own.firstMatch(asset);
    if (own == null) return asset;
    final role = GameCharacter.byName(own[1])!;
    final actor = playing(role);
    if (actor == role) return asset;
    final wanted = own[2]!;
    final actorFriend = actor.friend;
    if (actorFriend != null) {
      if (!inStory && _showsAnAction(wanted)) return asset;
      return actorFriend.asset(_friendPose(wanted));
    }
    for (final picture in [
      wanted,
      ...?_closest[wanted],
      if (inStory) ...?_closestInStory[wanted],
      if (inStory) 'pose_waving',
    ]) {
      if (actor.has(picture)) {
        return actor.cousin?.asset(picture) ??
            'assets/characters/yako/$picture.png';
      }
    }
    return asset;
  }

  static bool _showsAnAction(String picture) =>
      picture.startsWith('values_') || picture.startsWith('noor_');

  static FriendPose _friendPose(String picture) => switch (picture) {
    'pose_waving' || 'world_boat' => FriendPose.waving,
    'pose_jumping' ||
    'pose_clapping' ||
    'pose_high_five' ||
    'pose_thumbs_up' ||
    'react_star' ||
    'world_balloons' ||
    'expression_proud' ||
    'expression_thumbs_up' => FriendPose.cheering,
    'expression_happy' ||
    'expression_laughing' ||
    'music_singing' => FriendPose.laughing,
    _ => FriendPose.standing,
  };

  static const Map<String, String> _yakoForFriend = {
    'standing': 'turnaround_front',
    'waving': 'pose_waving',
    'laughing': 'pose_clapping',
    'cheering': 'pose_jumping',
  };

  /// Pictures that say the same thing, best first.
  static const Map<String, List<String>> _closest = {
    'app_icon': ['app_avatar'],
    // Lyna's own pictures.
    'expression_clapping': ['expression_proud'],
    'pose_hugging_teddy': ['pose_clapping'],
    'pose_sitting': ['learning_reading'],
    'react_star': ['pose_jumping'],
    'react_try_again': ['expression_thumbs_up', 'pose_thumbs_up'],
    'react_shh': ['learning_listening'],
    'pose_pointing_up': ['pose_pointing'],
    'music_xylophone': ['pose_clapping'],
    'music_drum': ['pose_clapping'],
    'music_singing': ['expression_laughing'],
    'art_painting': ['learning_drawing'],
    'play_magnifier': ['expression_curious'],
    'play_puzzle': ['expression_thinking'],
    'play_tower': ['learning_counting'],
    'play_robot_tablet': ['learning_reading'],
    'world_boat': ['pose_waving'],
    'world_balloons': ['pose_jumping'],
    'world_binoculars': ['expression_curious'],
    'world_shopping': ['pose_walking'],
    'noor_reading_quran': ['learning_listening'],
    'life_sleeping': ['expression_sleepy'],
    'values_giving_apple': ['values_giving'],
    'values_sharing_ball': ['values_sharing'],
    'values_sharing_cookies': ['values_sharing'],
    'values_reading_green_book': ['learning_reading'],
    'values_helping_basket': ['world_shopping'],
  };

  static const Map<String, List<String>> _closestInStory = {
    'values_thank_you': ['pose_clapping'],
    'values_football': ['pose_running'],
    'values_tidying': ['pose_pointing'],
    'values_dua': ['expression_happy'],
    'values_ramadan_lantern': ['pose_waving'],
  };

  /// What is said instead of the message [key] with this cast, or null when
  /// the message stays as it is.
  CastLine? line(String key) {
    if (isStandard) return null;
    if (key == 'homeGreeting') {
      final friend = hero.friend;
      return friend == null
          ? CastLine('castHello', [hero])
          : CastLine(friend.helloKey);
    }
    if (hero.friend?.helloKey == key) return const CastLine('homeGreeting');
    // The praise also follows the short tales, whose pictures show Yako.
    if (key == 'valuesFeelingsPraise') {
      return hero.isFriend ? null : const CastLine('praiseGreat');
    }
    final found = _lines[key];
    if (found == null) return null;
    final (template, roles, kidsOnly) = found;
    if (kidsOnly && hero.isFriend) return null;
    final actors = [for (final r in roles) playing(r)];
    var same = true;
    for (var i = 0; i < roles.length; i++) {
      same = same && actors[i] == roles[i];
    }
    return same ? null : CastLine(template, actors);
  }

  /// Messages that name a character: the template that says the same about
  /// someone else, whose places it names, and whether friends are left out
  /// (see [forActivity]).
  static const Map<String, (String, List<GameCharacter>, bool)> _lines = {
    'fourInARowInstruction': ('castFourInARow', [GameCharacter.yako], false),
    'codeInstruction': ('castCode', [GameCharacter.yako], false),
    'tictactoeTitle': ('castPlayWith', [GameCharacter.yako], false),
    'tictactoeInstruction': ('castTicTacToe', [GameCharacter.yako], false),
    'echoInstruction': ('castEcho', [GameCharacter.yako], false),
    'sleepGoodbye': ('castSleepy', [GameCharacter.yako], false),
    'noorPillarsInstruction': ('castPillars', [GameCharacter.yako], true),
    'noorRamadanInstruction': ('castRamadan', [GameCharacter.yako], true),
    'noorDuaInstruction': ('castDua', [GameCharacter.yako], true),
    'valuesFeelingsTitle': ('castFeelsTitle', [GameCharacter.yako], true),
    'valuesFeelingsQuestion': ('castFeels', [GameCharacter.yako], true),
    'storyFatiAppleTitle': ('castAppleTitle', [GameCharacter.fati], false),
    'storyFatiApple1': ('castHasApple', [GameCharacter.fati], false),
    'storyFatiApple2': ('castHungry', [GameCharacter.yako], false),
    'storyFatiApple3': ('castWhatToDo', [GameCharacter.fati], false),
    'storyFatiApple5': (
      'castEatTogether',
      [GameCharacter.yako, GameCharacter.fati],
      false,
    ),
    'storyJawharBallTitle': ('castBallTitle', [GameCharacter.jawhar], false),
    'storyJawharBall1': ('castLovesFootball', [GameCharacter.jawhar], false),
    'storyJawharBall2': ('castWantsTurn', [GameCharacter.fati], false),
    'storyJawharBall3': ('castWhatToDo', [GameCharacter.jawhar], false),
    'storyJawharBall4': (
      'castKick',
      [GameCharacter.fati, GameCharacter.jawhar],
      false,
    ),
    'storyJawharBall5': ('castCountGoals', [GameCharacter.jawhar], false),
    'storyJasmineTidyTitle': ('castTidyTitle', [GameCharacter.jasmine], false),
    'storyJasmineTidy2': ('castWhatToDo', [GameCharacter.jasmine], false),
    'storyJasmineTidy3': ('castHelpTidy', [GameCharacter.jasmine], false),
    'storyJasmineTidy6': ('castThankYou', [GameCharacter.jasmine], false),
    'storyRamadan4': ('castHasCookies', [GameCharacter.jasmine], false),
    'storyRamadan5': ('castCarriesFood', [GameCharacter.jawhar], false),
  };

  /// Every message a cast can change.
  static Iterable<String> get lineKeys => [
    'homeGreeting',
    'valuesFeelingsPraise',
    for (final f in Friend.values) f.helloKey,
    ..._lines.keys,
  ];

  @override
  bool operator ==(Object other) =>
      other is Cast && other.hero == hero && other.inStory == inStory;

  @override
  int get hashCode => Object.hash(hero, inStory);
}

/// A sentence with the names filled in: an ARB message ([key]) and who it is
/// about. Without [who] it is an ordinary message.
class CastLine {
  const CastLine(this.key, [this.who = const []]);

  final String key;
  final List<GameCharacter> who;

  /// The clip in `assets/audio/<lang>/ui/`, for example `castHungry_fati`.
  String get clip => [key, for (final c in who) c.name].join('_');
}

/// Yako's pictures in `assets/characters/yako/`.
const Set<String> yakoPictures = {
  'app_avatar',
  'app_icon',
  'art_painting',
  'expression_curious',
  'expression_happy',
  'expression_laughing',
  'expression_proud',
  'expression_sad',
  'expression_sleepy',
  'expression_surprised',
  'expression_thinking',
  'expression_thumbs_up',
  'learning_counting',
  'learning_drawing',
  'learning_listening',
  'learning_reading',
  'life_sleeping',
  'music_drum',
  'music_singing',
  'music_xylophone',
  'noor_eid_gift',
  'noor_iftar_date',
  'noor_reading_quran',
  'play_magnifier',
  'play_puzzle',
  'play_robot_tablet',
  'play_tower',
  'pose_clapping',
  'pose_high_five',
  'pose_jumping',
  'pose_pointing',
  'pose_pointing_up',
  'pose_running',
  'pose_thumbs_up',
  'pose_walking',
  'pose_waving',
  'react_shh',
  'react_star',
  'react_try_again',
  'turnaround_back',
  'turnaround_front',
  'turnaround_side_left',
  'turnaround_three_quarter_left',
  'turnaround_three_quarter_right',
  'values_djellaba',
  'values_dua',
  'values_giving',
  'values_ramadan_lantern',
  'values_sharing',
  'values_washing_hands',
  'world_balloons',
  'world_binoculars',
  'world_boat',
  'world_shopping',
};
