import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../widgets/yako_image.dart';
import '../../world/world.dart';
import '../scene_choice/scene_choice_screen.dart';
import '../sequence/sequence_screen.dart';
import 'feeling_face.dart';
import '../../widgets/picture_art.dart';

// Activities of Values House (feelings, good manners, helping and sharing).
// Kept here so world.dart only needs one line for the island.

/// Values House's colour, also used by its activities.
const Color valuesColor = Color(0xFFC8643B);

/// Placeholder pictures of scenes, manners and helping steps until the
/// illustrator's art arrives.
const Map<String, IconData> valuesIcons = {
  // Feelings stories.
  'tower': Icons.widgets_rounded,
  'present': Icons.card_giftcard_rounded,
  'bedtime': Icons.bedtime_rounded,
  'drawing': Icons.brush_rounded,
  'park': Icons.park_rounded,
  'balloon': Icons.air_rounded,
  'puzzle': Icons.extension_rounded,
  // Magic words.
  'please': Icons.back_hand_rounded,
  'thank_you': Icons.favorite_rounded,
  'sorry': Icons.healing_rounded,
  'hello': Icons.waving_hand_rounded,
  'excuse_me': Icons.record_voice_over_rounded,
  'bump': Icons.people_alt_rounded,
  'toy': Icons.toys_rounded,
  'school': Icons.school_rounded,
  'talking': Icons.forum_rounded,
  'water': Icons.local_drink_rounded,
  'coat': Icons.checkroom_rounded,
  'spill': Icons.water_drop_rounded,
  'new_friend': Icons.child_care_rounded,
  'market': Icons.storefront_rounded,
  'neighbour': Icons.home_rounded,
};

/// Placeholder pictures of the helping routines' steps.
const Map<String, IconData> helpingPictures = {
  'pick_up': Icons.toys_rounded,
  'in_box': Icons.move_to_inbox_rounded,
  'close_lid': Icons.inventory_2_rounded,
  'on_shelf': Icons.shelves,
  'tablecloth': Icons.table_restaurant_rounded,
  'plates': Icons.dinner_dining_rounded,
  'bread': Icons.bakery_dining_rounded,
  'call_family': Icons.groups_rounded,
  'fill_can': Icons.water_drop_rounded,
  'carry_can': Icons.directions_walk_rounded,
  'pour': Icons.shower_rounded,
  'bloom': Icons.local_florist_rounded,
  'wash_hands': Icons.clean_hands_rounded,
  'break_bread': Icons.pie_chart_rounded,
  'give_piece': Icons.volunteer_activism_rounded,
  'eat_together': Icons.diversity_3_rounded,
};

/// Illustrated helping steps (`assets/pictures/values/step_<key>.png`).
final Map<String, String> helpingStepArt = {
  for (final key in helpingPictures.keys)
    key: 'assets/pictures/values/step_$key.png',
};

/// Illustrated magic words (`assets/pictures/values/`), and existing
/// pictures that fit a scene until its own vignette is drawn.
const Map<String, String> valuesArt = {
  // Feelings stories (yako_scenes_09 to 12).
  'tower': 'assets/pictures/values/feel_tower.png',
  'present': 'assets/pictures/values/feel_present.png',
  'bedtime': 'assets/pictures/values/feel_bedtime.png',
  'drawing': 'assets/pictures/values/feel_drawing.png',
  'park': 'assets/pictures/values/feel_park.png',
  'balloon': 'assets/pictures/values/feel_balloon.png',
  'puzzle': 'assets/pictures/values/feel_puzzle.png',
  // Magic-words scenes (yako_scenes_13 to 15).
  'bump': 'assets/pictures/values/scene_bump.png',
  'toy': 'assets/pictures/values/scene_toy.png',
  'school': 'assets/pictures/values/scene_school.png',
  'talking': 'assets/pictures/values/scene_talking.png',
  'water': 'assets/pictures/values/scene_water.png',
  'coat': 'assets/pictures/values/scene_coat.png',
  'spill': 'assets/pictures/values/scene_spill.png',
  'new_friend': 'assets/pictures/values/scene_new_friend.png',
  'market': 'assets/pictures/values/scene_market.png',
  'neighbour': 'assets/pictures/values/scene_neighbour.png',
  'please': 'assets/pictures/values/word_please.png',
  'thank_you': 'assets/pictures/values/word_thank_you.png',
  'sorry': 'assets/pictures/values/word_sorry.png',
  'hello': 'assets/pictures/values/word_hello.png',
  'excuse_me': 'assets/pictures/values/word_excuse_me.png',
};

/// Draws a values picture: a feeling face, a picture, or an icon.
Widget valuesPicture(String key, double size) {
  final feeling = Feeling.byName(key);
  if (feeling != null) return FeelingFace(feeling, size: size);
  final art = valuesArt[key];
  if (art != null) {
    return PictureArt(
      art,
      size: size,
      fallback: valuesIcons[key] ?? Icons.help_rounded,
      fallbackColor: valuesColor,
    );
  }
  return Icon(
    valuesIcons[key] ?? Icons.help_rounded,
    size: size,
    color: valuesColor,
  );
}

final ActivityEntry yakoFeelings = ActivityEntry(
  id: 'values_feelings',
  titleKey: 'valuesFeelingsTitle',
  title: (l10n) => l10n.valuesFeelingsTitle,
  picture: YakoPose.happy.assetPath,
  icon: Icons.emoji_emotions_rounded,
  builder: (_) => SceneChoiceScreen(
    assetPath: 'assets/content/values/feelings.json',
    questionKey: 'valuesFeelingsQuestion',
    question: (l10n) => l10n.valuesFeelingsQuestion,
    praiseKey: 'valuesFeelingsPraise',
    praise: (l10n) => l10n.valuesFeelingsPraise,
    picture: valuesPicture,
    color: valuesColor,
  ),
);

final ActivityEntry magicWords = ActivityEntry(
  id: 'values_manners',
  titleKey: 'valuesMannersTitle',
  title: (l10n) => l10n.valuesMannersTitle,
  picture: 'assets/characters/yako/values_giving.png',
  icon: Icons.auto_awesome_rounded,
  builder: (_) => SceneChoiceScreen(
    assetPath: 'assets/content/values/manners.json',
    questionKey: 'valuesMannersQuestion',
    question: (l10n) => l10n.valuesMannersQuestion,
    praiseKey: 'valuesMannersPraise',
    praise: (l10n) => l10n.valuesMannersPraise,
    picture: valuesPicture,
    color: valuesColor,
  ),
);

/// A helping routine: its content pack and what Yako asks.
class HelpingRoutine {
  const HelpingRoutine(this.pack, this.instructionKey, this.instruction);

  final String pack;
  final String instructionKey;
  final String Function(AppLocalizations l10n) instruction;

  String get assetPath => 'assets/content/values/$pack.json';

  /// The illustrated routine (`assets/pictures/values/help_<pack>.png`).
  String get scene => 'assets/pictures/values/help_$pack.png';
}

final List<HelpingRoutine> helpingRoutines = [
  HelpingRoutine(
    'tidy_toys',
    'valuesHelpingToysInstruction',
    (l10n) => l10n.valuesHelpingToysInstruction,
  ),
  HelpingRoutine(
    'set_table',
    'valuesHelpingTableInstruction',
    (l10n) => l10n.valuesHelpingTableInstruction,
  ),
  HelpingRoutine(
    'water_plant',
    'valuesHelpingPlantInstruction',
    (l10n) => l10n.valuesHelpingPlantInstruction,
  ),
  HelpingRoutine(
    'share_snack',
    'valuesHelpingShareInstruction',
    (l10n) => l10n.valuesHelpingShareInstruction,
  ),
];

int _nextRoutine = 0;

/// Each visit to Helping hands brings the next routine, so children meet
/// them all.
HelpingRoutine nextHelpingRoutine() =>
    helpingRoutines[_nextRoutine++ % helpingRoutines.length];

final ActivityEntry helpingHands = ActivityEntry(
  id: 'values_helping',
  titleKey: 'valuesHelpingTitle',
  title: (l10n) => l10n.valuesHelpingTitle,
  picture: 'assets/characters/yako/values_sharing.png',
  icon: Icons.volunteer_activism_rounded,
  builder: (_) => const HelpingHandsScreen(),
);

/// Helping hands: a helping routine to put in order on the shared sequence
/// template. The routine is chosen once, when the screen opens.
class HelpingHandsScreen extends StatefulWidget {
  const HelpingHandsScreen({super.key, this.routine});

  /// Fixed in tests; otherwise the next routine in turn.
  final HelpingRoutine? routine;

  @override
  State<HelpingHandsScreen> createState() => _HelpingHandsScreenState();
}

class _HelpingHandsScreenState extends State<HelpingHandsScreen> {
  late final HelpingRoutine _routine = widget.routine ?? nextHelpingRoutine();

  @override
  Widget build(BuildContext context) => SequenceScreen(
    assetPath: _routine.assetPath,
    instructionKey: _routine.instructionKey,
    instruction: _routine.instruction,
    pictures: helpingStepArt,
    icons: helpingPictures,
    scene: _routine.scene,
    color: valuesColor,
  );
}

/// Placeholder pictures of the good deeds' answer cards.
const Map<String, IconData> goodDeedIcons = {
  'share': Icons.volunteer_activism_rounded,
  'help': Icons.handshake_rounded,
  'tidy': Icons.inventory_2_rounded,
  'plants': Icons.local_florist_rounded,
  'animals': Icons.pets_rounded,
  'thanks': Icons.favorite_rounded,
  'clean': Icons.clean_hands_rounded,
};

/// Draws a good-deed answer card: Yako doing the deed
/// (`assets/pictures/values/deed_<key>.png`), or its icon if missing.
Widget goodDeedPicture(String key, double size) => PictureArt(
  goodDeedIcons.containsKey(key)
      ? 'assets/pictures/values/deed_$key.png'
      : null,
  size: size,
  fallback: goodDeedIcons[key] ?? Icons.help_rounded,
  fallbackColor: valuesColor,
);

/// Good deeds: a cousin (Fati, Jasmine or Jawhar) does something kind; the
/// child names the good deed. Scene-choice template with the cousins'
/// values pictures.
final ActivityEntry goodDeeds = ActivityEntry(
  id: 'values_good_deeds',
  titleKey: 'gamesBDeedsTitle',
  title: (l10n) => l10n.gamesBDeedsTitle,
  picture: 'assets/characters/jasmine/values_helping_hand.png',
  icon: Icons.favorite_rounded,
  builder: (_) => SceneChoiceScreen(
    assetPath: 'assets/content/values/good_deeds.json',
    questionKey: 'gamesBDeedsQuestion',
    question: (l10n) => l10n.gamesBDeedsQuestion,
    praiseKey: 'gamesBDeedsPraise',
    praise: (l10n) => l10n.gamesBDeedsPraise,
    picture: goodDeedPicture,
    color: valuesColor,
  ),
);

final List<ActivityEntry> valuesActivities = [
  yakoFeelings,
  magicWords,
  helpingHands,
  goodDeeds,
];
