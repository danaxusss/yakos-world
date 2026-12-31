import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../app/app_services.dart';
import '../audio/voice.dart';
import '../characters/cousin_life.dart';
import '../l10n/generated/app_localizations.dart';
import '../profiles/avatars.dart';
import '../tv/tv_shelf_screen.dart';
import '../widgets/parent_gate.dart';
import '../widgets/yako_image.dart';
import '../world/island_screen.dart';
import '../world/world.dart';
import '../world/world_map.dart';
import 'hero_picker_screen.dart';
import 'parent_area_screen.dart';
import '../rewards/sticker_book_screen.dart';
import '../app/theme.dart';
import '../app/transitions.dart';
import '../widgets/big_round_button.dart';

/// Yako's world: Yako, who talks when tapped, and the map of islands. No
/// words for the child to read.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _say(BuildContext context, String text, String clipKey) {
    final lang = Localizations.localeOf(context).languageCode;
    AppServices.of(context).voice.say(
      Utterance(text, clips: ['assets/audio/$lang/ui/$clipKey.mp3']),
      language: lang,
    );
  }

  void _openIsland(BuildContext context, Island island) {
    final l10n = AppLocalizations.of(context);
    if (!island.isOpen) {
      _say(context, l10n.islandComingSoon, 'islandComingSoon');
      return;
    }
    _say(context, island.name(l10n), island.nameKey);
    Navigator.of(context).push(
      IslandRoute<void>(
        color: island.color,
        builder: (_) => IslandScreen(island: island),
      ),
    );
  }

  void _pickPlayer(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final settings = AppServices.of(context).settings;
    _say(context, l10n.whoIsPlaying, 'whoIsPlaying');
    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Wrap(
            spacing: 24,
            runSpacing: 24,
            alignment: WrapAlignment.center,
            children: [
              for (final profile in settings.profiles)
                Semantics(
                  button: true,
                  label: profile.name,
                  child: GestureDetector(
                    onTap: () {
                      settings.selectProfile(profile.id);
                      Navigator.of(context).pop();
                    },
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AvatarCircle(profile.avatar, size: 112),
                        const SizedBox(height: 8),
                        Text(profile.name),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([
      AppServices.of(context).settings,
      AppServices.of(context).tv,
    ]),
    builder: (context, _) => _build(context),
  );

  Widget _build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final settings = AppServices.of(context).settings;
    final player = settings.activeProfile;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              Row(
                children: [
                  if (player != null && settings.profiles.length > 1)
                    Semantics(
                      button: true,
                      label: l10n.whoIsPlaying,
                      child: GestureDetector(
                        onTap: () => _pickPlayer(context),
                        child: AvatarCircle(player.avatar, size: 80),
                      ),
                    ),
                  const SizedBox(width: 12),
                  BigRoundButton(
                    icon: Icons.auto_stories_rounded,
                    label: l10n.stickerBookTitle,
                    color: YakoColors.terracotta,
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const StickerBookScreen(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  BigRoundButton(
                    icon: Icons.face_rounded,
                    picture: 'assets/characters/yako/app_avatar.png',
                    label: l10n.heroChange,
                    color: Colors.white,
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const HeroPickerScreen(),
                      ),
                    ),
                  ),
                  if (settings.parent.tv &&
                      AppServices.of(context).tv.shelf.isNotEmpty) ...[
                    const SizedBox(width: 12),
                    BigRoundButton(
                      icon: Icons.live_tv_rounded,
                      label: l10n.tvTitle,
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const TvShelfScreen(),
                        ),
                      ),
                    ),
                  ],
                  const Spacer(),
                  ParentGateButton(
                    hint: l10n.parentGateHint,
                    onUnlocked: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const ParentAreaScreen(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    // Yako and the cousin grow with the screen, so on a phone
                    // the map keeps most of the width.
                    final h = constraints.maxHeight;
                    final w = constraints.maxWidth;
                    final yakoHeight = min(240.0, min(h * 0.62, w * 0.45));
                    final cousinHeight = min(130.0, min(h * 0.36, w * 0.25));
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Semantics(
                          button: true,
                          label: l10n.homeGreeting,
                          child: GestureDetector(
                            onTap: () => _say(
                              context,
                              l10n.homeGreeting,
                              'homeGreeting',
                            ),
                            child: YakoImage(
                              YakoPose.waving,
                              height: yakoHeight,
                            ),
                          ),
                        ),
                        // His cousins take turns peeking in beside him.
                        PeekingCousins(height: cousinHeight),
                        const SizedBox(width: 12),
                        Expanded(
                          child: WorldMap(
                            islands: [
                              for (final island in worldIslands)
                                if (island.id != 'noor' ||
                                    settings.parent.noorGarden)
                                  island,
                            ],
                            onIslandTap: (island) =>
                                _openIsland(context, island),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
