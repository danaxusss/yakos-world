import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app/app_services.dart';
import '../app/theme.dart';
import '../audio/voice.dart';
import '../characters/friends.dart';
import '../l10n/generated/app_localizations.dart';
import '../rewards/activity_scope.dart';
import '../widgets/big_round_button.dart';
import '../widgets/micro_motion.dart';
import '../widgets/yako_image.dart';
import 'world.dart';

/// One island: Yako and the island's friend point at the activities, one big
/// picture tile each. The friend says hello when the island opens.
class IslandScreen extends StatefulWidget {
  const IslandScreen({super.key, required this.island});

  final Island island;

  /// Pause before the friend's hello, so the island's name is heard first.
  static const Duration helloDelay = Duration(milliseconds: 1400);

  @override
  State<IslandScreen> createState() => _IslandScreenState();
}

class _IslandScreenState extends State<IslandScreen> {
  Timer? _hello;

  Island get island => widget.island;

  @override
  void initState() {
    super.initState();
    _hello = Timer(IslandScreen.helloDelay, _sayHello);
  }

  @override
  void dispose() {
    _hello?.cancel();
    super.dispose();
  }

  void _sayHello() {
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final friend = island.friend;
    AppServices.of(context).voice.say(
      Utterance(
        friend.hello(l10n),
        clips: ['assets/audio/$lang/ui/${friend.helloKey}.mp3'],
      ),
      language: lang,
    );
  }

  void _open(BuildContext context, ActivityEntry activity) {
    _hello?.cancel();
    final l10n = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    AppServices.of(context).voice.say(
      Utterance(
        activity.title(l10n),
        clips: ['assets/audio/$lang/ui/${activity.titleKey}.mp3'],
      ),
      language: lang,
    );
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => ActivityScope(
          activityId: activity.id,
          friend: island.friend,
          child: Builder(builder: activity.builder),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final language = Localizations.localeOf(context).languageCode;
    // Only the games that suit the child's age band and language.
    final band = AppServices.maybeOf(context)?.settings.ageBand;
    final activities = [
      for (final a in island.activities)
        if (band == null ? a.isFor(language) : a.isAvailable(language, band)) a,
    ];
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
                      // Yako points at the tiles, also in right-to-left, with
                      // the island's friend beside him.
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          FriendView(
                            island.friend,
                            height: 150,
                            onTap: _sayHello,
                          ),
                          Transform.flip(
                            flipX:
                                Directionality.of(context) == TextDirection.rtl,
                            child: const YakoImage(
                              YakoPose.pointing,
                              height: 220,
                            ),
                          ),
                        ],
                      ),
                      for (final (i, activity) in activities.indexed)
                        PopIn(
                          delay: PopIn.stagger(i, activities.length),
                          child: ActivityTile(
                            label: activity.title(l10n),
                            picture: activity.picture,
                            icon: activity.icon,
                            color: island.color,
                            onTap: () => _open(context, activity),
                          ),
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
      child: Squishy(
        depth: 0.06,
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
      ),
    );
  }
}
