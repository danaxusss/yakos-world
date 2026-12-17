import 'package:material_ui/material_ui.dart';

import '../widgets/yako_image.dart';
import '../world/world.dart';
import 'art/drawing_screen.dart';
import 'music/echo_screen.dart';
import 'music/music_pad_screen.dart';
import 'shapes/color_shape_screen.dart';
import 'zoo/animal_sounds_screen.dart';

// Activities of the creative islands (Music Studio, Art Corner, Discovery
// Zoo). Kept here so world.dart only needs one line per island.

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

final List<ActivityEntry> artActivities = [freeDrawing, findTheColour];

final ActivityEntry animalSounds = ActivityEntry(
  id: 'animal_sounds',
  titleKey: 'zooTitle',
  title: (l10n) => l10n.zooTitle,
  picture: YakoPose.listening.assetPath,
  icon: Icons.pets_rounded,
  builder: (_) => const AnimalSoundsScreen(),
);

final List<ActivityEntry> zooActivities = [animalSounds];
