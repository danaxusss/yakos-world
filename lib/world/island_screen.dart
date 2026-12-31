import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app/app_services.dart';
import '../app/theme.dart';
import '../audio/voice.dart';
import '../characters/cast_scope.dart';
import '../characters/friends.dart';
import '../l10n/generated/app_localizations.dart';
import '../rewards/activity_scope.dart';
import '../rewards/stickers.dart';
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

  /// Below this height (a phone held sideways) the tiles go in one row.
  static const double compactHeight = 420;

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
          child: ActivityCast(
            activityId: activity.id,
            noor: island.id == 'noor',
            child: Builder(builder: activity.builder),
          ),
        ),
      ),
    );
  }

  /// Yako points at the tiles, also in right-to-left, with the island's
  /// friend beside him.
  Widget _characters(double yakoHeight, double friendHeight) => Row(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      FriendView(island.friend, height: friendHeight, onTap: _sayHello),
      Transform.flip(
        flipX: Directionality.of(context) == TextDirection.rtl,
        child: YakoImage(YakoPose.pointing, height: yakoHeight),
      ),
    ],
  );

  Widget _tile(
    BuildContext context,
    List<ActivityEntry> activities,
    int i, {
    double size = ActivityTile.maxSize,
  }) {
    final activity = activities[i];
    return PopIn(
      delay: PopIn.stagger(i, activities.length),
      child: ActivityTile(
        label: activity.title(AppLocalizations.of(context)),
        sticker: stickerPicture(activity.id),
        picture: activity.picture,
        icon: activity.icon,
        color: island.color,
        size: size,
        onTap: () => _open(context, activity),
      ),
    );
  }

  /// Tablets: the characters and the tiles wrap and scroll down.
  Widget _roomy(BuildContext context, List<ActivityEntry> activities) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 32,
        runSpacing: 24,
        children: [
          _characters(220, 150),
          for (var i = 0; i < activities.length; i++)
            _tile(context, activities, i),
        ],
      ),
    ),
  );

  /// Short screens (a phone held sideways): the characters stand at the
  /// start and the tiles fill one row that scrolls sideways. The next tile
  /// peeks in at the edge, which shows there is more.
  Widget _compact(
    BuildContext context,
    List<ActivityEntry> activities,
    double height,
  ) {
    const pad = 12.0;
    final tile = (height - 2 * pad).clamp(
      ActivityTile.minSize,
      ActivityTile.maxSize,
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(start: pad, bottom: pad),
          child: _characters(height * 0.7, height * 0.42),
        ),
        Expanded(
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.all(pad),
            itemCount: activities.length,
            separatorBuilder: (_, _) => const SizedBox(width: 20),
            itemBuilder: (context, i) =>
                Center(child: _tile(context, activities, i, size: tile)),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final language = Localizations.localeOf(context).languageCode;
    // Only the games that suit the child's age band and language, unless a
    // parent chose to show every game.
    final settings = AppServices.maybeOf(context)?.settings;
    final showAll = settings?.parent.allGames ?? false;
    final band = showAll ? null : settings?.ageBand;
    final activities = [
      for (final a in island.activities)
        if (band == null ? a.isFor(language) : a.isAvailable(language, band)) a,
    ];
    return Scaffold(
      backgroundColor: Color.lerp(YakoColors.sand, island.color, 0.15),
      body: _Backdrop(
        island: island,
        child: SafeArea(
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
                    Image.asset(
                      islandPicture(island.id),
                      height: 88,
                      fit: BoxFit.contain,
                      excludeFromSemantics: true,
                      errorBuilder: (_, _, _) =>
                          Icon(island.icon, size: 64, color: island.color),
                    ),
                    const Spacer(),
                    const SizedBox(width: 88),
                  ],
                ),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) =>
                      constraints.maxHeight < IslandScreen.compactHeight
                      ? _compact(context, activities, constraints.maxHeight)
                      : _roomy(context, activities),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The island's scene behind the tiles, softened with a light veil so the
/// tiles and the characters stand out.
class _Backdrop extends StatelessWidget {
  const _Backdrop({required this.island, required this.child});

  final Island island;
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      Image.asset(
        islandScene(island.id),
        fit: BoxFit.cover,
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
      ),
      ColoredBox(color: YakoColors.sand.withValues(alpha: 0.45)),
      child,
    ],
  );
}

class ActivityTile extends StatelessWidget {
  const ActivityTile({
    super.key,
    required this.label,
    required this.sticker,
    required this.picture,
    required this.icon,
    required this.color,
    required this.onTap,
    this.size = maxSize,
  });

  static const double maxSize = 200;

  /// Smallest tile on a short screen, still well above the touch target.
  static const double minSize = 140;

  final double size;
  final String label;

  /// The game's own round sticker, so a child who can't read yet can tell
  /// the games apart.
  final String sticker;

  /// Shown with [icon] while a new game has no sticker picture yet.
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
              dimension: size,
              child: Padding(
                padding: EdgeInsets.all(size * 0.04),
                child: Image.asset(
                  sticker,
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.medium,
                  excludeFromSemantics: true,
                  errorBuilder: (_, _, _) => _withoutSticker(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _withoutSticker() => Stack(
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
        child: Icon(icon, color: Colors.white, size: size * 0.22),
      ),
    ],
  );
}
