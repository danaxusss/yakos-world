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

/// Illustrated magic words (`assets/pictures/values/`), and existing
/// pictures that fit a scene until its own vignette is drawn.
const Map<String, String> valuesArt = {
  'tower': 'assets/pictures/stories/blocks.png',
  'puzzle': 'assets/pictures/stories/puzzle.png',
  'drawing': 'assets/characters/yako/learning_drawing.png',
  'toy': 'assets/pictures/stories/car.png',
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
  if (key == 'balloon') return BalloonAway(size: size);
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

/// A red balloon drifting up and away on its string, for "Yako's balloon
/// flew away" until the scene is illustrated.
class BalloonAway extends StatelessWidget {
  const BalloonAway({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(painter: BalloonAwayPainter()),
  );
}

class BalloonAwayPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    canvas.save();
    // Tilted, as if the wind carries it off.
    canvas.translate(w * 0.55, w * 0.4);
    canvas.rotate(0.3);
    final body = Rect.fromCenter(
      center: Offset.zero,
      width: w * 0.48,
      height: w * 0.58,
    );
    final outline = Paint()
      ..color = const Color(0xFF7A2A22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.025
      ..strokeCap = StrokeCap.round;
    // String, waving down from the knot.
    final top = Offset(0, body.bottom + w * 0.04);
    final string = Path()..moveTo(top.dx, top.dy);
    string.cubicTo(
      -w * 0.12,
      top.dy + w * 0.1,
      w * 0.1,
      top.dy + w * 0.18,
      -w * 0.04,
      top.dy + w * 0.3,
    );
    canvas.drawPath(string, outline..strokeWidth = w * 0.018);
    // Knot.
    final knot = Path()
      ..moveTo(-w * 0.04, body.bottom + w * 0.05)
      ..lineTo(w * 0.04, body.bottom + w * 0.05)
      ..lineTo(0, body.bottom - w * 0.01)
      ..close();
    canvas.drawPath(knot, Paint()..color = const Color(0xFFD64541));
    canvas.drawOval(body, Paint()..color = const Color(0xFFE5534B));
    canvas.drawOval(body, outline..strokeWidth = w * 0.025);
    // Shine.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(-body.width * 0.2, -body.height * 0.22),
        width: body.width * 0.18,
        height: body.height * 0.28,
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.7),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(BalloonAwayPainter old) => false;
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
    pictures: const {},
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

/// Draws a good-deed answer card.
Widget goodDeedPicture(String key, double size) => Icon(
  goodDeedIcons[key] ?? Icons.help_rounded,
  size: size,
  color: valuesColor,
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
