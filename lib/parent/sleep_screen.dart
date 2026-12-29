import 'package:material_ui/material_ui.dart';

import '../app/app_services.dart';
import '../audio/voice.dart';
import '../l10n/generated/app_localizations.dart';
import '../widgets/parent_gate.dart';
import '../widgets/yako_image.dart';
import 'play_time.dart';

/// Wraps the whole app and shows "Yako is sleeping" once the active child's
/// daily time is up. A parent can unlock 10 more minutes.
class PlayTimeGate extends StatefulWidget {
  const PlayTimeGate({super.key, required this.child});

  final Widget child;

  @override
  State<PlayTimeGate> createState() => _PlayTimeGateState();
}

class _PlayTimeGateState extends State<PlayTimeGate> {
  PlayTimeTracker? _tracker;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final services = AppServices.of(context);
    _tracker ??= PlayTimeTracker(services.db, services.settings);
  }

  @override
  void dispose() {
    _tracker?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tracker = _tracker!;
    return ListenableBuilder(
      listenable: tracker,
      builder: (context, child) {
        final sleeping = tracker.isTimeUp;
        return Stack(
          children: [
            PlayTimeScope(
              sleeping: sleeping,
              child: ExcludeSemantics(
                excluding: sleeping,
                child: AbsorbPointer(absorbing: sleeping, child: child),
              ),
            ),
            if (sleeping) Positioned.fill(child: SleepScreen(tracker: tracker)),
          ],
        );
      },
      child: widget.child,
    );
  }
}

/// Tells the screens below [PlayTimeGate] whether Yako is asleep on top of
/// them, so a playing video can stop.
class PlayTimeScope extends InheritedWidget {
  const PlayTimeScope({
    super.key,
    required this.sleeping,
    required super.child,
  });

  final bool sleeping;

  static bool sleepingOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PlayTimeScope>()?.sleeping ??
      false;

  @override
  bool updateShouldNotify(PlayTimeScope old) => sleeping != old.sleeping;
}

/// The gentle goodbye from the plan: no countdown, no failure, just Yako
/// going to sleep.
class SleepScreen extends StatefulWidget {
  const SleepScreen({super.key, required this.tracker});

  final PlayTimeTracker tracker;

  /// Time a parent gives with one unlock.
  static const Duration extraTime = Duration(minutes: 10);

  @override
  State<SleepScreen> createState() => _SleepScreenState();
}

class _SleepScreenState extends State<SleepScreen> {
  bool _spoken = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_spoken) return;
    _spoken = true;
    final l10n = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final voice = AppServices.of(context).voice;
    voice.stop().then(
      (_) => voice.say(
        Utterance(
          l10n.sleepGoodbye,
          clips: ['assets/audio/$lang/ui/sleepGoodbye.mp3'],
        ),
        language: lang,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Its own navigator, so the parent gate's question can open above it.
    return HeroControllerScope.none(
      child: Navigator(
        onGenerateRoute: (_) => PageRouteBuilder<void>(
          pageBuilder: (context, _, _) => _buildPage(context),
        ),
      ),
    );
  }

  Widget _buildPage(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: const Color(0xFF263B5E),
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: Semantics(
                label: l10n.sleepGoodbye,
                child: const YakoImage(YakoPose.sleeping, height: 320),
              ),
            ),
            PositionedDirectional(
              top: 12,
              end: 12,
              child: Container(
                decoration: const BoxDecoration(
                  color: Colors.white70,
                  shape: BoxShape.circle,
                ),
                child: ParentGateButton(
                  hint: l10n.moreTimeHint,
                  onUnlocked: () =>
                      widget.tracker.grantExtra(SleepScreen.extraTime),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
