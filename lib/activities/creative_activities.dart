import 'package:material_ui/material_ui.dart';

import '../widgets/yako_image.dart';
import '../world/world.dart';
import 'art/colouring_screen.dart';
import 'art/drawing_screen.dart';
import 'art/stamp_screen.dart';
import 'music/echo_screen.dart';
import 'music/loud_quiet_screen.dart';
import 'music/music_pad_screen.dart';
import 'music/song_box_screen.dart';
import 'rhymes/rhymes_screen.dart';
import 'scratch/scratch_screen.dart';
import 'shapes/color_shape_screen.dart';
import 'sort/picture_sort_screen.dart';
import 'sort/sort_it_screen.dart';
import 'zoo/animal_sounds_screen.dart';
import 'zoo/baby_animals_screen.dart';
import 'zoo/hiding_screen.dart';

// Activities of the creative islands (Music Studio, Art Corner, Discovery
// Zoo), plus Logic Forest's sorting game. Kept here so world.dart only needs one line per island.

final ActivityEntry musicPad = ActivityEntry(
  id: 'music_pad',
  titleKey: 'musicPadTitle',
  title: (l10n) => l10n.musicPadTitle,
  picture: YakoPose.happy.assetPath,
  icon: Icons.piano_rounded,
  builder: (_) => const MusicPadScreen(),
);

final ActivityEntry copyTheTune = ActivityEntry(
  id: 'echo',
  titleKey: 'echoTitle',
  title: (l10n) => l10n.echoTitle,
  picture: YakoPose.listening.assetPath,
  icon: Icons.hearing_rounded,
  builder: (_) => const EchoScreen(),
);

final ActivityEntry loudAndQuiet = ActivityEntry(
  id: 'loud_quiet',
  titleKey: 'gamesBLoudQuietTitle',
  title: (l10n) => l10n.gamesBLoudQuietTitle,
  picture: YakoPose.clapping.assetPath,
  icon: Icons.volume_up_rounded,
  builder: (_) => const LoudQuietScreen(),
);

/// Traditional nursery rhymes, read along line by line (songs wait for
/// recordings).
final ActivityEntry rhymes = ActivityEntry(
  id: 'rhymes',
  titleKey: 'rhymesTitle',
  title: (l10n) => l10n.rhymesTitle,
  picture: YakoPose.reading.assetPath,
  icon: Icons.menu_book_rounded,
  builder: (_) => const RhymesScreen(),
);

final ActivityEntry songBox = ActivityEntry(
  id: 'song_box',
  titleKey: 'songBoxTitle',
  title: (l10n) => l10n.songBoxTitle,
  picture: YakoPose.listening.assetPath,
  icon: Icons.queue_music_rounded,
  builder: (_) => const SongBoxScreen(),
);

final List<ActivityEntry> musicActivities = [
  musicPad,
  songBox,
  copyTheTune,
  loudAndQuiet,
  rhymes,
];

final ActivityEntry freeDrawing = ActivityEntry(
  id: 'drawing',
  titleKey: 'drawingTitle',
  title: (l10n) => l10n.drawingTitle,
  picture: YakoPose.proud.assetPath,
  icon: Icons.brush_rounded,
  builder: (_) => const DrawingScreen(),
);

final ActivityEntry findTheColour = ActivityEntry(
  id: 'colors',
  titleKey: 'colorsTitle',
  title: (l10n) => l10n.colorsTitle,
  picture: YakoPose.pointing.assetPath,
  icon: Icons.palette_rounded,
  builder: (_) => const ColorShapeScreen(),
);

final ActivityEntry colouringPages = ActivityEntry(
  id: 'colouring',
  titleKey: 'colouringTitle',
  title: (l10n) => l10n.colouringTitle,
  picture: YakoPose.drawing.assetPath,
  icon: Icons.format_color_fill_rounded,
  builder: (_) => const ColouringScreen(),
);

final ActivityEntry stampAPicture = ActivityEntry(
  id: 'stamps',
  titleKey: 'gamesBStampTitle',
  title: (l10n) => l10n.gamesBStampTitle,
  picture: YakoPose.happy.assetPath,
  icon: Icons.approval_rounded,
  builder: (_) => const StampScreen(),
);

final List<ActivityEntry> artActivities = [
  freeDrawing,
  colouringPages,
  stampAPicture,
  findTheColour,
];

final ActivityEntry animalSounds = ActivityEntry(
  id: 'animal_sounds',
  titleKey: 'zooTitle',
  title: (l10n) => l10n.zooTitle,
  picture: YakoPose.listening.assetPath,
  icon: Icons.pets_rounded,
  builder: (_) => const AnimalSoundsScreen(),
);

final ActivityEntry babyAnimals = ActivityEntry(
  id: 'baby_animals',
  titleKey: 'babyAnimalsTitle',
  title: (l10n) => l10n.babyAnimalsTitle,
  picture: YakoPose.happy.assetPath,
  icon: Icons.family_restroom_rounded,
  builder: (_) => const BabyAnimalsScreen(),
);

final ActivityEntry whereDoILive = ActivityEntry(
  id: 'zoo_homes',
  titleKey: 'gamesBHomesTitle',
  title: (l10n) => l10n.gamesBHomesTitle,
  picture: YakoPose.pointing.assetPath,
  icon: Icons.cottage_rounded,
  builder: (_) => PictureSortScreen(
    assetPath: 'assets/content/zoo/homes.json',
    instructionKey: 'gamesBHomesInstruction',
    instruction: (l10n) => l10n.gamesBHomesInstruction,
  ),
);

final ActivityEntry whosHiding = ActivityEntry(
  id: 'zoo_hiding',
  titleKey: 'gamesBHidingTitle',
  title: (l10n) => l10n.gamesBHidingTitle,
  picture: YakoPose.curious.assetPath,
  icon: Icons.grass_rounded,
  builder: (_) => const HidingScreen(),
);

/// Rub coloured tiles away to find the hidden animal (idea from GCompris's
/// "touch the screen" activities, rebuilt from scratch).
final ActivityEntry scratchAndFind = ActivityEntry(
  id: 'zoo_scratch',
  titleKey: 'scratchTitle',
  title: (l10n) => l10n.scratchTitle,
  picture: YakoPose.curious.assetPath,
  icon: Icons.auto_fix_high_rounded,
  builder: (_) => const ScratchScreen(),
);

final List<ActivityEntry> zooActivities = [
  animalSounds,
  babyAnimals,
  whereDoILive,
  whosHiding,
  scratchAndFind,
];

/// Logic Forest: sort things into two baskets by colour or by shape.
final ActivityEntry sortIt = ActivityEntry(
  id: 'sort_it',
  titleKey: 'sortItTitle',
  title: (l10n) => l10n.sortItTitle,
  picture: YakoPose.pointing.assetPath,
  icon: Icons.shopping_basket_rounded,
  builder: (_) => const SortItScreen(),
);
