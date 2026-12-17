import 'package:material_ui/material_ui.dart';

import '../../widgets/picture_art.dart';
import '../../world/world.dart';
import '../sequence/sequence_screen.dart';
import 'dua_screen.dart';
import 'kind_choice_screen.dart';
import 'surah_screens.dart';

/// Pictures for the wudu steps (tools/art/make_pictures.py).
final Map<String, String> wuduPictures = {
  for (final name in [
    'bismillah', 'hands', 'mouth', 'nose', 'face', 'arms', 'head', 'ears',
    'feet', //
  ])
    name: picturePath('noor/wudu', name),
};

/// Pictures for the salah positions. Only Yako is drawn praying.
final Map<String, String> salahPictures = {
  for (final name in ['takbir', 'qiyam', 'ruku', 'sujud', 'jalsa', 'taslim'])
    name: picturePath('noor/salah', name),
};

/// Noor Garden (Islam and values). Kept here so the island's activities can
/// grow without touching the shared world file.
final List<ActivityEntry> noorActivities = [
  ActivityEntry(
    id: 'noor_surahs',
    titleKey: 'noorSurahsTitle',
    title: (l10n) => l10n.noorSurahsTitle,
    picture: 'assets/characters/yako/learning_reading.png',
    icon: Icons.menu_book_rounded,
    builder: (_) => const SurahsScreen(),
  ),
  ActivityEntry(
    id: 'noor_wudu',
    titleKey: 'noorWuduTitle',
    title: (l10n) => l10n.noorWuduTitle,
    picture: 'assets/characters/yako/values_washing_hands.png',
    icon: Icons.water_drop_rounded,
    builder: (_) => SequenceScreen(
      assetPath: 'assets/content/noor/wudu.json',
      instructionKey: 'noorWuduInstruction',
      instruction: (l10n) => l10n.noorWuduInstruction,
      pictures: wuduPictures,
      color: noorGreen,
    ),
  ),
  ActivityEntry(
    id: 'noor_salah',
    titleKey: 'noorSalahTitle',
    title: (l10n) => l10n.noorSalahTitle,
    picture: 'assets/characters/yako/values_djellaba.png',
    icon: Icons.mosque_rounded,
    builder: (_) => SequenceScreen(
      assetPath: 'assets/content/noor/salah.json',
      instructionKey: 'noorSalahInstruction',
      instruction: (l10n) => l10n.noorSalahInstruction,
      pictures: salahPictures,
      color: noorGreen,
    ),
  ),
  ActivityEntry(
    id: 'noor_dua',
    titleKey: 'noorDuaTitle',
    title: (l10n) => l10n.noorDuaTitle,
    picture: 'assets/characters/yako/values_dua.png',
    icon: Icons.wb_twilight_rounded,
    builder: (_) => const DuaScreen(),
  ),
  ActivityEntry(
    id: 'noor_kind',
    titleKey: 'noorKindTitle',
    title: (l10n) => l10n.noorKindTitle,
    picture: 'assets/characters/yako/values_sharing.png',
    icon: Icons.favorite_rounded,
    builder: (_) => const KindChoiceScreen(),
  ),
];
