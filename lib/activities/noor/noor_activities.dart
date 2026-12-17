import 'package:material_ui/material_ui.dart';

import '../../world/world.dart';
import '../sequence/sequence_screen.dart';
import 'dua_screen.dart';
import 'kind_choice_screen.dart';
import 'surah_screens.dart';

/// Placeholder pictures for the wudu steps until the illustrator's art
/// arrives.
const Map<String, IconData> wuduPictures = {
  'bismillah': Icons.record_voice_over_rounded,
  'hands': Icons.clean_hands_rounded,
  'mouth': Icons.water_drop_rounded,
  'nose': Icons.air_rounded,
  'face': Icons.face_rounded,
  'arms': Icons.pan_tool_rounded,
  'head': Icons.psychology_rounded,
  'ears': Icons.hearing_rounded,
  'feet': Icons.directions_walk_rounded,
};

/// Placeholder pictures for the salah positions. Yako's own poses replace
/// them; no other person is ever drawn praying.
const Map<String, IconData> salahPictures = {
  'takbir': Icons.front_hand_rounded,
  'qiyam': Icons.accessibility_new_rounded,
  'ruku': Icons.south_rounded,
  'sujud': Icons.keyboard_double_arrow_down_rounded,
  'jalsa': Icons.self_improvement_rounded,
  'taslim': Icons.waving_hand_rounded,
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
