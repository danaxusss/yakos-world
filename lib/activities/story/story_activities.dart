import 'package:material_ui/material_ui.dart';

import '../../characters/cousins.dart';
import '../../world/world.dart';
import 'story_screen.dart';
import 'story_strings.dart';

// Stories of the Story Tree island, starring Yako's cousins. Kept here so
// world.dart only needs one line for the island.

/// Story Tree's colour, also used by its stories.
const Color storyColor = Color(0xFF9B5DA5);

/// One story on the island: its pack id, title key, card cousin and icon.
class StoryInfo {
  const StoryInfo(
    this.id,
    this.titleKey,
    this.cousin,
    this.icon, {
    this.picture,
  });

  /// Pack in `assets/content/stories/<id>.json`.
  final String id;
  final String titleKey;

  /// The cousin whose round face is on the story's card.
  final Cousin cousin;

  /// Sticker icon.
  final IconData icon;

  /// Card picture, when the story has its own; the cousin's face otherwise.
  final String? picture;
}

const List<StoryInfo> storyInfos = [
  StoryInfo(
    'fati_apple',
    'storyFatiAppleTitle',
    Cousin.fati,
    Icons.volunteer_activism_rounded,
  ),
  StoryInfo(
    'jawhar_ball',
    'storyJawharBallTitle',
    Cousin.jawhar,
    Icons.sports_soccer_rounded,
  ),
  StoryInfo(
    'jasmine_tidy',
    'storyJasmineTidyTitle',
    Cousin.jasmine,
    Icons.menu_book_rounded,
  ),
  StoryInfo(
    'ramadan_lantern',
    'storyRamadanTitle',
    Cousin.jasmine,
    Icons.nightlight_round,
    picture: 'assets/characters/jasmine/values_ramadan_lantern.png',
  ),
];

final List<ActivityEntry> storyActivities = [
  for (final info in storyInfos)
    ActivityEntry(
      id: 'story_${info.id}',
      titleKey: info.titleKey,
      title: (l10n) => storyText(l10n, info.titleKey),
      picture: info.picture ?? info.cousin.avatar,
      icon: info.icon,
      builder: (_) => StoryScreen(storyId: info.id, color: storyColor),
    ),
];
