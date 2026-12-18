import 'package:material_ui/material_ui.dart';

import '../../widgets/picture_art.dart';
import '../../world/world.dart';
import '../sequence/sequence_screen.dart';
import 'dua_screen.dart';
import 'kind_choice_screen.dart';
import 'noor_quiz_screen.dart';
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
  ActivityEntry(
    id: 'noor_creation',
    titleKey: 'noorCreationTitle',
    title: (l10n) => l10n.noorCreationTitle,
    picture: 'assets/characters/yako/expression_curious.png',
    icon: Icons.wb_sunny_rounded,
    builder: (_) => NoorQuizScreen(
      assetPath: 'assets/content/noor/creation.json',
      instructionKey: 'noorCreationInstruction',
      instruction: (l10n) => l10n.noorCreationInstruction,
      doneKey: 'noorCreationDone',
      done: (l10n) => l10n.noorCreationDone,
    ),
  ),
  ActivityEntry(
    id: 'noor_ramadan',
    titleKey: 'noorRamadanTitle',
    title: (l10n) => l10n.noorRamadanTitle,
    picture: 'assets/characters/yako/values_ramadan_lantern.png',
    icon: Icons.nightlight_round,
    builder: (_) => NoorQuizScreen(
      assetPath: 'assets/content/noor/ramadan_eid.json',
      instructionKey: 'noorRamadanInstruction',
      instruction: (l10n) => l10n.noorRamadanInstruction,
    ),
  ),
  // Twelve of the beautiful names of Allah: tap each gift to discover a
  // name and hear what it means. No wrong answers.
  ActivityEntry(
    id: 'noor_names',
    titleKey: 'noorNamesTitle',
    title: (l10n) => l10n.noorNamesTitle,
    picture: 'assets/characters/yako/expression_happy.png',
    icon: Icons.auto_awesome_rounded,
    builder: (_) => NoorQuizScreen(
      assetPath: 'assets/content/noor/names_of_allah.json',
      instructionKey: 'noorNamesInstruction',
      instruction: (l10n) => l10n.noorNamesInstruction,
      doneKey: 'noorNamesDone',
      done: (l10n) => l10n.noorNamesDone,
    ),
  ),
  ActivityEntry(
    id: 'noor_pillars',
    titleKey: 'noorPillarsTitle',
    title: (l10n) => l10n.noorPillarsTitle,
    picture: 'assets/characters/yako/values_giving.png',
    icon: Icons.account_balance_rounded,
    builder: (_) => NoorQuizScreen(
      assetPath: 'assets/content/noor/pillars.json',
      instructionKey: 'noorPillarsInstruction',
      instruction: (l10n) => l10n.noorPillarsInstruction,
    ),
  ),
];
