import 'package:material_ui/material_ui.dart';

import '../widgets/yako_image.dart';
import '../world/world.dart';
import 'art/colouring_screen.dart';
import 'art/drawing_screen.dart';
import 'music/echo_screen.dart';
import 'music/music_pad_screen.dart';
import 'shapes/color_shape_screen.dart';
import 'sort/sort_it_screen.dart';
import 'zoo/animal_sounds_screen.dart';
import 'zoo/baby_animals_screen.dart';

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

final List<ActivityEntry> musicActivities = [musicPad, copyTheTune];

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

final List<ActivityEntry> artActivities = [
  freeDrawing,
  colouringPages,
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

final List<ActivityEntry> zooActivities = [animalSounds, babyAnimals];

/// Logic Forest: sort things into two baskets by colour or by shape.
final ActivityEntry sortIt = ActivityEntry(
  id: 'sort_it',
  titleKey: 'sortItTitle',
  title: (l10n) => l10n.sortItTitle,
  picture: YakoPose.pointing.assetPath,
  icon: Icons.shopping_basket_rounded,
  builder: (_) => const SortItScreen(),
);
