import 'package:material_ui/material_ui.dart';

import '../widgets/yako_image.dart';
import '../world/world.dart';
import 'music/music_pad_screen.dart';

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

final List<ActivityEntry> musicActivities = [musicPad];
