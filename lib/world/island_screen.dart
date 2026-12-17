import 'package:material_ui/material_ui.dart';

import '../app/app_services.dart';
import '../app/theme.dart';
import '../audio/voice.dart';
import '../l10n/generated/app_localizations.dart';
import '../widgets/big_round_button.dart';
import '../widgets/yako_image.dart';
import 'world.dart';

/// One island: Yako points at the activities, one big picture tile each.
class IslandScreen extends StatelessWidget {
  const IslandScreen({super.key, required this.island});

  final Island island;

  void _open(BuildContext context, ActivityEntry activity) {
    final l10n = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    AppServices.of(context).voice.say(
      Utterance(
        activity.title(l10n),
        clips: ['assets/audio/$lang/ui/${activity.titleKey}.mp3'],
      ),
      language: lang,
    );
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: activity.builder));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: Color.lerp(YakoColors.sand, island.color, 0.15),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  BigRoundButton(
                    icon: Icons.home_rounded,
                    label: l10n.homeButton,
                    color: YakoColors.olive,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  const Spacer(),
                  Icon(island.icon, size: 64, color: island.color),
                  const Spacer(),
                  const SizedBox(width: 88),
                ],
              ),
            ),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 32,
                    runSpacing: 24,
                    children: [
                      // Yako points at the tiles, also in right-to-left.
                      Transform.flip(
                        flipX: Directionality.of(context) == TextDirection.rtl,
                        child: const YakoImage(YakoPose.pointing, height: 220),
                      ),
                      for (final activity in island.activities.where(
                        (a) => a.isFor(
                          Localizations.localeOf(context).languageCode,
                        ),
                      ))
                        ActivityTile(
                          label: activity.title(l10n),
                          picture: activity.picture,
                          icon: activity.icon,
                          color: island.color,
                          onTap: () => _open(context, activity),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ActivityTile extends StatelessWidget {
  const ActivityTile({
    super.key,
    required this.label,
    required this.picture,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String label;
  final String picture;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: color,
        borderRadius: BorderRadius.circular(32),
        elevation: 4,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox.square(
            dimension: 200,
            child: Stack(
              children: [
                Positioned.fill(
                  top: 12,
                  child: Image.asset(
                    picture,
                    fit: BoxFit.contain,
                    alignment: Alignment.bottomCenter,
                    excludeFromSemantics: true,
                  ),
                ),
                PositionedDirectional(
                  top: 10,
                  start: 10,
                  child: Icon(icon, color: Colors.white, size: 44),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
