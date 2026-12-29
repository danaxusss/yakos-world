import 'package:material_ui/material_ui.dart';

import '../activities/drag_match/letter_match_screen.dart';
import '../activities/creative_activities.dart';
import '../activities/island_games_more.dart';
import '../activities/memory/memory_screen.dart';
import '../activities/tracing/tracing_screen.dart';
import '../activities/number_choice/number_beach_games.dart';
import '../activities/number_choice/number_choice_screen.dart';
import '../activities/picture_choice/picture_choice_screen.dart';
import '../activities/robot/robot_screen.dart';
import '../activities/picture_choice/picture_game.dart';
import '../activities/noor/noor_activities.dart';
import '../activities/books/book_shelf_screen.dart';
import '../activities/story/story_activities.dart';
import '../activities/values/values_activities.dart';
import '../activities/tap_choice/letter_sounds_screen.dart';
import '../characters/friends.dart';
import '../l10n/generated/app_localizations.dart';
import '../profiles/age_band.dart';
import '../widgets/yako_image.dart';

/// An activity that can be started from an island.
class ActivityEntry {
  const ActivityEntry({
    required this.id,
    required this.titleKey,
    required this.title,
    required this.picture,
    required this.icon,
    required this.builder,
    this.languages,
    this.minBand = AgeBand.littleExplorers,
    this.maxBand = AgeBand.brightStars,
  });

  final String id;

  /// Youngest and oldest age bands that see this activity on the island.
  /// Most games suit every band and only change their difficulty. Games
  /// that need tracing, reading, money or planning start at 3–4, and the
  /// clock at 4–6.
  final AgeBand minBand;
  final AgeBand maxBand;

  bool suits(AgeBand band) =>
      band.index >= minBand.index && band.index <= maxBand.index;

  /// Whether a child in [band] playing in [language] sees this activity.
  bool isAvailable(String language, AgeBand band) =>
      isFor(language) && suits(band);

  /// UI languages that show this activity, e.g. `{'ar'}` for harakat.
  /// `null` (the default) shows it in every language.
  final Set<String>? languages;

  bool isFor(String language) => languages?.contains(language) ?? true;

  /// ARB key of the title; its voice clip is `ui/<titleKey>.mp3`.
  final String titleKey;
  final String Function(AppLocalizations l10n) title;

  /// Asset path of the tile picture.
  final String picture;
  final IconData icon;
  final WidgetBuilder builder;
}

/// The illustration of the island with [islandId] on the world map.
String islandPicture(String islandId) =>
    'assets/pictures/islands/$islandId.png';

/// The scene behind the games of the island with [islandId].
String islandScene(String islandId) {
  final scene = switch (islandId) {
    'letters' => 'meadow',
    'numbers' => 'sea',
    'logic' => 'forest',
    'robots' => 'workshop',
    'zoo' => 'savanna',
    'music' => 'music_room',
    'art' => 'art_studio',
    'values' => 'home',
    'stories' => 'park',
    _ => 'garden',
  };
  return 'assets/pictures/scenes/$scene.jpg';
}

/// One island of the world map: a learning domain from the plan.
class Island {
  const Island({
    required this.id,
    required this.nameKey,
    required this.name,
    required this.icon,
    required this.color,
    required this.friend,
    this.activities = const [],
  });

  final String id;

  /// ARB key of the name; its voice clip is `ui/<nameKey>.mp3`.
  final String nameKey;
  final String Function(AppLocalizations l10n) name;
  final IconData icon;
  final Color color;

  /// Yako's friend who lives on this island and greets the child there.
  final Friend friend;
  final List<ActivityEntry> activities;

  /// Islands without activities yet are shown asleep and say "coming soon".
  bool get isOpen => activities.isNotEmpty;
}

final ActivityEntry letterSounds = ActivityEntry(
  id: 'letter_sounds',
  titleKey: 'letterSoundsTitle',
  title: (l10n) => l10n.letterSoundsTitle,
  picture: YakoPose.listening.assetPath,
  icon: Icons.music_note_rounded,
  builder: (_) => const LetterSoundsScreen(),
);

final ActivityEntry memoryMatch = ActivityEntry(
  id: 'memory',
  titleKey: 'memoryTitle',
  title: (l10n) => l10n.memoryTitle,
  picture: YakoPose.puzzle.assetPath,
  icon: Icons.style_rounded,
  builder: (_) => const MemoryScreen(),
);

final ActivityEntry countTheFish = ActivityEntry(
  id: 'counting',
  titleKey: 'countingTitle',
  title: (l10n) => l10n.countingTitle,
  picture: YakoPose.counting.assetPath,
  icon: Icons.set_meal_rounded,
  builder: (_) => NumberChoiceScreen(game: countingGame),
);

final ActivityEntry addTheShells = ActivityEntry(
  id: 'adding',
  titleKey: 'addingTitle',
  title: (l10n) => l10n.addingTitle,
  picture: YakoPose.clapping.assetPath,
  icon: Icons.add_circle_rounded,
  builder: (_) => NumberChoiceScreen(game: addingGame),
);

final ActivityEntry findTheNumber = ActivityEntry(
  id: 'find_number',
  titleKey: 'findNumberTitle',
  title: (l10n) => l10n.findNumberTitle,
  picture: YakoPose.searching.assetPath,
  icon: Icons.hearing_rounded,
  builder: (_) => NumberChoiceScreen(game: findNumberGame),
);

final ActivityEntry whatComesNext = ActivityEntry(
  id: 'next_number',
  titleKey: 'nextNumberTitle',
  title: (l10n) => l10n.nextNumberTitle,
  picture: YakoPose.pointingUp.assetPath,
  icon: Icons.format_list_numbered_rounded,
  builder: (_) => NumberChoiceScreen(game: nextNumberGame),
);

final ActivityEntry takeAwayShells = ActivityEntry(
  id: 'subtract',
  titleKey: 'subtractTitle',
  title: (l10n) => l10n.subtractTitle,
  picture: YakoPose.balloons.assetPath,
  icon: Icons.remove_circle_rounded,
  builder: (_) => NumberChoiceScreen(game: subtractGame),
);

final ActivityEntry whatTimeIsIt = ActivityEntry(
  id: 'clock',
  minBand: AgeBand.youngLearners,
  titleKey: 'clockTitle',
  title: (l10n) => l10n.clockTitle,
  picture: YakoPose.surprised.assetPath,
  icon: Icons.schedule_rounded,
  builder: (_) => NumberChoiceScreen(game: clockGame),
);

final ActivityEntry dirhamShop = ActivityEntry(
  id: 'dirham_shop',
  minBand: AgeBand.curiousMinds,
  titleKey: 'dirhamTitle',
  title: (l10n) => l10n.dirhamTitle,
  picture: YakoPose.shopping.assetPath,
  icon: Icons.storefront_rounded,
  builder: (_) => NumberChoiceScreen(game: dirhamGame),
);

final ActivityEntry harakat = ActivityEntry(
  id: 'harakat',
  minBand: AgeBand.curiousMinds,
  titleKey: 'harakatTitle',
  title: (l10n) => l10n.harakatTitle,
  picture: YakoPose.curious.assetPath,
  icon: Icons.record_voice_over_rounded,
  languages: const {'ar'},
  builder: (_) => LetterSoundsScreen(
    activity: 'harakat',
    instruction: (l10n, sound) => l10n.harakatInstruction(sound),
    instructionKey: 'harakatInstruction',
  ),
);

final ActivityEntry blending = ActivityEntry(
  id: 'blending',
  minBand: AgeBand.curiousMinds,
  titleKey: 'blendingTitle',
  title: (l10n) => l10n.blendingTitle,
  picture: YakoPose.clapping.assetPath,
  icon: Icons.join_inner_rounded,
  languages: const {'en'},
  builder: (_) => LetterSoundsScreen(
    activity: 'blending',
    instruction: (l10n, sound) => l10n.blendingInstruction(sound),
    instructionKey: 'blendingInstruction',
  ),
);

final ActivityEntry sightWords = ActivityEntry(
  id: 'sight_words',
  minBand: AgeBand.curiousMinds,
  titleKey: 'sightWordsTitle',
  title: (l10n) => l10n.sightWordsTitle,
  picture: YakoPose.proud.assetPath,
  icon: Icons.visibility_rounded,
  languages: const {'en'},
  builder: (_) => LetterSoundsScreen(
    activity: 'sight_words',
    instruction: (l10n, sound) => l10n.sightWordsInstruction(sound),
    instructionKey: 'sightWordsInstruction',
  ),
);

final ActivityEntry syllables = ActivityEntry(
  id: 'syllables',
  minBand: AgeBand.curiousMinds,
  titleKey: 'syllablesTitle',
  title: (l10n) => l10n.syllablesTitle,
  picture: YakoPose.clapping.assetPath,
  icon: Icons.join_inner_rounded,
  languages: const {'fr'},
  builder: (_) => LetterSoundsScreen(
    activity: 'syllables',
    instruction: (l10n, sound) => l10n.syllablesInstruction(sound),
    instructionKey: 'syllablesInstruction',
  ),
);

/// Letter tracing in the app's language: `assets/content/tracing/<lang>.json`.
final ActivityEntry traceLetters = ActivityEntry(
  id: 'trace_letters',
  minBand: AgeBand.curiousMinds,
  titleKey: 'tracingLettersTitle',
  title: (l10n) => l10n.tracingLettersTitle,
  picture: YakoPose.drawing.assetPath,
  icon: Icons.gesture_rounded,
  builder: (context) {
    final lang = Localizations.localeOf(context).languageCode;
    return TracingScreen(
      packName: lang,
      skillPrefix: '$lang.trace',
      fontFamily: lang == 'ar' ? 'NotoNaskhArabic' : 'Andika',
      rounds: 5,
    );
  },
);

final ActivityEntry letterMatch = ActivityEntry(
  id: 'letter_match',
  titleKey: 'letterMatchTitle',
  title: (l10n) => l10n.letterMatchTitle,
  picture: YakoPose.reading.assetPath,
  icon: Icons.compare_arrows_rounded,
  builder: (_) => const LetterMatchScreen(),
);

final ActivityEntry traceNumbers = ActivityEntry(
  id: 'trace_numbers',
  minBand: AgeBand.curiousMinds,
  titleKey: 'tracingNumbersTitle',
  title: (l10n) => l10n.tracingNumbersTitle,
  picture: YakoPose.drawing.assetPath,
  icon: Icons.gesture_rounded,
  builder: (_) =>
      const TracingScreen(packName: 'numbers', skillPrefix: 'math.trace'),
);

final ActivityEntry patterns = ActivityEntry(
  id: 'patterns',
  titleKey: 'patternsTitle',
  title: (l10n) => l10n.patternsTitle,
  picture: YakoPose.tower.assetPath,
  icon: Icons.linear_scale_rounded,
  builder: (_) => PictureChoiceScreen(game: patternsGame),
);

final ActivityEntry oddOneOut = ActivityEntry(
  id: 'odd_one_out',
  titleKey: 'oddOneOutTitle',
  title: (l10n) => l10n.oddOneOutTitle,
  picture: YakoPose.searching.assetPath,
  icon: Icons.search_rounded,
  builder: (_) => PictureChoiceScreen(game: oddOneOutGame),
);

final ActivityEntry bigAndSmall = ActivityEntry(
  id: 'big_and_small',
  titleKey: 'bigAndSmallTitle',
  title: (l10n) => l10n.bigAndSmallTitle,
  picture: YakoPose.jumping.assetPath,
  icon: Icons.unfold_more_rounded,
  builder: (_) => PictureChoiceScreen(game: bigAndSmallGame),
);

final ActivityEntry moreOrFewer = ActivityEntry(
  id: 'more_or_fewer',
  titleKey: 'moreOrFewerTitle',
  title: (l10n) => l10n.moreOrFewerTitle,
  picture: YakoPose.proud.assetPath,
  icon: Icons.balance_rounded,
  builder: (_) => PictureChoiceScreen(game: moreOrFewerGame),
);

final ActivityEntry shapesHunt = ActivityEntry(
  id: 'shape_hunt',
  titleKey: 'shapeHuntTitle',
  title: (l10n) => l10n.shapeHuntTitle,
  picture: YakoPose.binoculars.assetPath,
  icon: Icons.category_rounded,
  builder: (_) => PictureChoiceScreen(game: shapeHuntGame),
);

final driveBip = ActivityEntry(
  id: 'robot_drive',
  titleKey: 'robotDriveTitle',
  title: (l10n) => l10n.robotDriveTitle,
  picture: YakoPose.tablet.assetPath,
  icon: Icons.smart_toy_rounded,
  builder: (_) => const RobotScreen(packName: 'drive'),
);

final planBipPath = ActivityEntry(
  id: 'robot_plan',
  minBand: AgeBand.curiousMinds,
  titleKey: 'robotPlanTitle',
  title: (l10n) => l10n.robotPlanTitle,
  picture: YakoPose.tablet.assetPath,
  icon: Icons.route_rounded,
  builder: (_) => const RobotScreen(packName: 'plan'),
);

final fixBipPath = ActivityEntry(
  id: 'robot_fix',
  minBand: AgeBand.curiousMinds,
  titleKey: 'robotFixTitle',
  title: (l10n) => l10n.robotFixTitle,
  picture: YakoPose.tablet.assetPath,
  icon: Icons.build_rounded,
  builder: (_) => const RobotScreen(packName: 'fix'),
);

final collectBipStars = ActivityEntry(
  id: 'robot_collect',
  titleKey: 'gamesBRobotCollectTitle',
  title: (l10n) => l10n.gamesBRobotCollectTitle,
  picture: YakoPose.tablet.assetPath,
  icon: Icons.stars_rounded,
  builder: (_) => const RobotScreen(packName: 'collect'),
);

/// The islands in map order (mirrored automatically in Arabic).
final List<Island> worldIslands = [
  Island(
    id: 'letters',
    friend: Friend.kiki,
    nameKey: 'islandLetters',
    name: (l10n) => l10n.islandLetters,
    icon: Icons.abc_rounded,
    color: const Color(0xFF2B7A9B),
    activities: [
      letterSounds,
      letterMatch,
      traceLetters,
      harakat,
      blending,
      sightWords,
      syllables,
      ...moreLetterGames,
    ],
  ),
  Island(
    id: 'numbers',
    friend: Friend.jamal,
    nameKey: 'islandNumbers',
    name: (l10n) => l10n.islandNumbers,
    icon: Icons.calculate_rounded,
    color: const Color(0xFFD9A441),
    activities: [
      countTheFish,
      findTheNumber,
      addTheShells,
      takeAwayShells,
      whatComesNext,
      traceNumbers,
      moreOrFewer,
      shapesHunt,
      whatTimeIsIt,
      dirhamShop,
      ...moreNumberGames,
    ],
  ),
  Island(
    id: 'logic',
    friend: Friend.qonfod,
    nameKey: 'islandLogic',
    name: (l10n) => l10n.islandLogic,
    icon: Icons.extension_rounded,
    color: const Color(0xFF7A8B3C),
    activities: [
      memoryMatch,
      patterns,
      oddOneOut,
      bigAndSmall,
      sortIt,
      ...moreLogicGames,
    ],
  ),
  Island(
    id: 'robots',
    friend: Friend.bip,
    nameKey: 'islandRobots',
    name: (l10n) => l10n.islandRobots,
    icon: Icons.smart_toy_rounded,
    color: const Color(0xFF6B5CA5),
    activities: [driveBip, planBipPath, fixBipPath, collectBipStars],
  ),
  Island(
    id: 'zoo',
    friend: Friend.bellarej,
    nameKey: 'islandZoo',
    name: (l10n) => l10n.islandZoo,
    icon: Icons.pets_rounded,
    color: const Color(0xFF4E9A8A),
    activities: zooActivities,
  ),
  Island(
    id: 'music',
    friend: Friend.mimi,
    nameKey: 'islandMusic',
    name: (l10n) => l10n.islandMusic,
    icon: Icons.music_note_rounded,
    color: const Color(0xFFC94F6D),
    activities: musicActivities,
  ),
  Island(
    id: 'art',
    friend: Friend.tala,
    nameKey: 'islandArt',
    name: (l10n) => l10n.islandArt,
    icon: Icons.palette_rounded,
    color: const Color(0xFFE08A2E),
    activities: artActivities,
  ),
  Island(
    id: 'values',
    friend: Friend.salma,
    nameKey: 'islandValues',
    name: (l10n) => l10n.islandValues,
    icon: Icons.volunteer_activism_rounded,
    color: valuesColor,
    activities: valuesActivities,
  ),
  Island(
    id: 'stories',
    // Salma the dove: "Let's be kind together" suits stories about kindness.
    friend: Friend.salma,
    nameKey: 'storyIslandName',
    name: (l10n) => l10n.storyIslandName,
    icon: Icons.park_rounded,
    color: storyColor,
    activities: [...storyActivities, pictureBooksActivity(storyColor)],
  ),
  Island(
    id: 'noor',
    friend: Friend.salma,
    nameKey: 'islandNoor',
    name: (l10n) => l10n.islandNoor,
    icon: Icons.mosque_rounded,
    color: const Color(0xFF3E8E5E),
    activities: noorActivities,
  ),
];
