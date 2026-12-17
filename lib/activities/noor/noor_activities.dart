import 'package:material_ui/material_ui.dart';

import '../../world/world.dart';
import 'surah_screens.dart';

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
];
