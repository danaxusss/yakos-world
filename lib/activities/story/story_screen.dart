import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../app/app_services.dart';
import '../../app/theme.dart';
import '../../audio/sounds.dart';
import '../../audio/voice.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../rewards/celebration.dart';
import '../../widgets/big_round_button.dart';
import '../../widgets/screen_fit.dart';
import 'story_objects.dart';
import 'story_pack.dart';
import 'story_session.dart';
import 'story_strings.dart';

/// The story template: a picture story told page by page. Each page shows
/// a scene with its characters, says one short line, and asks for a small
/// action (tap a character, choose a picture, count things). Big arrows turn
/// the pages; they follow the reading direction, so they mirror in Arabic.
class StoryScreen extends StatefulWidget {
  const StoryScreen({
    super.key,
    required this.storyId,
    this.color = YakoColors.terracotta,
    this.story,
    this.random,
  });

  /// Pack in `assets/content/stories/<storyId>.json`.
  final String storyId;
  final Color color;

  /// Injected in tests; loaded from the pack otherwise.
  final Story? story;
  final Random? random;

  @override
  State<StoryScreen> createState() => _StoryScreenState();
}

class _StoryScreenState extends State<StoryScreen> {
  StorySession? _session;
  Story? _story;

  /// Bumped on every tap of a character or object, so it bounces again.
  final Map<String, int> _bounces = {};

  /// Bumped when the child tries to turn a page too early: the things to
  /// tap wiggle.
  int _hint = 0;
  String? _wobble;
  Timer? _wobbleTimer;

  /// The page last shown, to slide the next one in from the right side.
  int _shownPage = 0;
  bool _turnedForward = true;

  AppServices get _services => AppServices.of(context);
  String get _lang => Localizations.localeOf(context).languageCode;

  @override
  void initState() {
    super.initState();
    final story = widget.story;
    if (story != null) {
      _story = story;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _precache(story);
        _start();
      });
    } else {
      Story.load(widget.storyId).then((s) {
        if (!mounted) return;
        _story = s;
        _precache(s);
        _start();
      });
    }
  }

  /// Decodes every picture of the story up front, so a page turn never shows
  /// an empty scene while its characters load.
  void _precache(Story story) {
    for (final asset in story.assets) {
      unawaited(precacheImage(AssetImage(asset), context, onError: (_, _) {}));
    }
  }

  @override
  void dispose() {
    _wobbleTimer?.cancel();
    super.dispose();
  }

  void _say(String text, List<String> clips) =>
      _services.voice.say(Utterance(text, clips: clips), language: _lang);

  String _ui(String key) => 'assets/audio/$_lang/ui/$key.mp3';

  String _text(String key) => storyText(AppLocalizations.of(context), key);

  void _start() {
    setState(() {
      _session = StorySession(
        _story!,
        little: storyIsLittle(_services.settings.ageBand),
        random: widget.random,
      );
      _bounces.clear();
      _hint = 0;
    });
    _tellPage();
  }

  void _tellPage() {
    final line = _session!.page.line;
    _say(_text(line), [_ui(line)]);
  }

  void _bounce(String id) => _bounces[id] = (_bounces[id] ?? 0) + 1;

  void _tapCharacter(int i) {
    final session = _session!;
    final wasDone = session.pageDone;
    setState(() {
      session.tapCharacter(i);
      _bounce('c${session.index}.$i');
    });
    _services.sounds.play(Sfx.giggle);
    if (!wasDone && session.isFinished) _feedback('', const []);
  }

  void _choose(StoryOption option) {
    final session = _session!;
    final l10n = AppLocalizations.of(context);
    final praise = session.page.interaction.praise;
    switch (session.choose(option)) {
      case StoryChoiceOutcome.kind:
        _services.sounds.play(Sfx.correct);
        _feedback(_text(praise), [_ui(praise)]);
      case StoryChoiceOutcome.shown:
        _services.sounds.play(Sfx.tap);
        _feedback(l10n.storyKindShown, [_ui('storyKindShown')]);
      case StoryChoiceOutcome.thinkAgain:
        _say(l10n.storyThinkAgain, [_ui('storyThinkAgain')]);
        _services.sounds.play(Sfx.tryAgain);
        _wobbleTimer?.cancel();
        _wobble = option.id;
        _wobbleTimer = Timer(const Duration(milliseconds: 500), () {
          if (mounted) setState(() => _wobble = null);
        });
      case StoryChoiceOutcome.ignored:
        _services.sounds.play(Sfx.tap);
        return;
    }
    setState(() {
      for (var i = 0; i < session.page.characters.length; i++) {
        _bounce('c${session.index}.$i');
      }
    });
  }

  void _count(int i) {
    final session = _session!;
    _services.sounds.play(Sfx.tap);
    final n = session.countTap(i);
    if (n == null) return;
    setState(() => _bounce('o${session.index}.$i'));
    final clip = 'assets/audio/$_lang/numbers/$n.mp3';
    if (session.pageDone) {
      final l10n = AppLocalizations.of(context);
      _services.sounds.play(Sfx.correct);
      _feedback('$n! ${l10n.praiseGreat}', [clip, _ui('praiseGreat')]);
    } else {
      _say('$n', [clip]);
    }
  }

  /// Says [text]; when it finishes the story, adds "The end!" and the
  /// celebration.
  void _feedback(String text, List<String> clips) {
    if (!_session!.isFinished) {
      _say(text, clips);
      return;
    }
    final l10n = AppLocalizations.of(context);
    _say(
      [
        text,
        l10n.storyTheEnd,
        l10n.celebration,
      ].where((s) => s.isNotEmpty).join(' '),
      [...clips, _ui('storyTheEnd'), _ui('celebration')],
    );
    unawaited(celebrateFinish(context));
  }

  void _forward() {
    final session = _session!;
    if (!session.pageDone) {
      // Not yet: show what to do, and say the line again.
      setState(() => _hint++);
      _tellPage();
      return;
    }
    if (session.next()) {
      setState(() {});
      _tellPage();
    }
  }

  void _backward() {
    if (_session!.back()) {
      setState(() {});
      _tellPage();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final session = _session;
    return Scaffold(
      backgroundColor: Color.lerp(YakoColors.sand, widget.color, 0.1),
      body: SafeArea(
        child: session == null
            ? const Center(child: CircularProgressIndicator())
            : Padding(
                padding: const EdgeInsets.all(12),
                child: isShortScreen(context)
                    ? _shortLayout(l10n, session)
                    : Column(
                        children: [
                          _topBar(l10n, session),
                          const SizedBox(height: 10),
                          Expanded(child: _pageView(session)),
                          const SizedBox(height: 10),
                          _bottomBar(l10n, session),
                        ],
                      ),
              ),
      ),
    );
  }

  Widget _homeButton(AppLocalizations l10n) => BigRoundButton(
    icon: Icons.home_rounded,
    label: l10n.homeButton,
    color: YakoColors.olive,
    onPressed: () {
      _services.voice.stop();
      Navigator.of(context).pop();
    },
  );

  Widget _repeatButton(AppLocalizations l10n) => BigRoundButton(
    icon: Icons.volume_up_rounded,
    label: l10n.repeatButton,
    color: YakoColors.terracotta,
    onPressed: _tellPage,
  );

  Widget _line(StorySession session, {required bool short}) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(24),
    child: InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: _tellPage,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: short ? 6 : 12),
        child: Center(
          heightFactor: 1,
          child: Text(
            _text(session.page.line),
            key: const ValueKey('storyLine'),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: short ? 20 : 26),
          ),
        ),
      ),
    ),
  );

  Widget _topBar(AppLocalizations l10n, StorySession session) => Row(
    children: [
      _homeButton(l10n),
      const SizedBox(width: 12),
      Expanded(child: _line(session, short: false)),
      const SizedBox(width: 12),
      _repeatButton(l10n),
    ],
  );

  /// Phone held sideways: the buttons stand at the two sides, so the picture
  /// gets the full height.
  Widget _shortLayout(AppLocalizations l10n, StorySession session) => Row(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [_homeButton(l10n), _backButton(l10n, session)],
      ),
      const SizedBox(width: 10),
      Expanded(
        child: Column(
          children: [
            _line(session, short: true),
            const SizedBox(height: 8),
            Expanded(child: _pageView(session)),
          ],
        ),
      ),
      const SizedBox(width: 10),
      Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [_repeatButton(l10n), _forwardButton(l10n, session)],
      ),
    ],
  );

  Widget _pageView(StorySession session) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final page = session.page;
    if (session.index != _shownPage) {
      _turnedForward = session.index > _shownPage;
      _shownPage = session.index;
    }
    final current = ValueKey('page${session.index}');
    // Pages slide like a book in the reading direction: forward comes in
    // from the right in English and French, from the left in Arabic.
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final from = pageSlideFrom(forward: _turnedForward, rtl: rtl);
    return ClipRRect(
      borderRadius: BorderRadius.circular(32),
      child: AnimatedSwitcher(
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 450),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, animation) {
          // The outgoing page runs the animation backwards, so it leaves
          // towards the opposite side.
          final incoming = child.key == current;
          return SlideTransition(
            position: Tween<Offset>(
              begin: Offset(incoming ? from : -from, 0),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          );
        },
        child: Stack(
          key: current,
          children: [
            Positioned.fill(child: StoryBackground(page.scene)),
            Positioned.fill(
              child: LayoutBuilder(
                builder: (context, constraints) =>
                    _pageContent(session, constraints.maxHeight),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pageContent(StorySession session, double height) {
    final page = session.page;
    final type = page.interaction.type;
    final objects = session.countObjects;
    // Sizes follow the room on screen, never below a toddler-safe target.
    final optionSize = (height * 0.4 - 36).clamp(56.0, 150.0);
    final objectSize = (height * 0.22).clamp(minTouchTarget, 96.0);
    final band = switch (type) {
      StoryInteractionType.choose => optionSize + 36,
      StoryInteractionType.count => objectSize + 12,
      StoryInteractionType.tap => 0.0,
    };
    final characterHeight = (height - band - 32).clamp(80.0, 320.0);
    // Scaled down, never cut, on small screens.
    final characters = FittedBox(
      fit: BoxFit.scaleDown,
      alignment: band == 0 ? Alignment.bottomCenter : Alignment.center,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < page.characters.length; i++)
            Padding(
              // Someone drawn to the waist stands behind the page's lower edge.
              padding: EdgeInsets.fromLTRB(
                28,
                0,
                28,
                band == 0 && !_waistUp(session, i) ? 24 : 0,
              ),
              child: _character(session, i, characterHeight),
            ),
        ],
      ),
    );
    return Column(
      children: [
        if (type == StoryInteractionType.count)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 16,
              children: [
                for (var i = 0; i < objects.length; i++)
                  _countObject(session, i, objects[i], objectSize),
              ],
            ),
          ),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(top: 8, bottom: band == 0 ? 0 : 8),
            child: characters,
          ),
        ),
        if (type == StoryInteractionType.choose)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (final option in session.options)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: _optionCard(session, option, optionSize),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  /// Wiggles things to tap after an early tap on the arrow.
  Widget _hinting({required Widget child, required bool active}) {
    if (!active) return child;
    return TweenAnimationBuilder<double>(
      key: ValueKey('hint$_hint'),
      tween: Tween(begin: _hint == 0 ? 1 : 0, end: 1),
      duration: const Duration(milliseconds: 600),
      builder: (context, t, child) =>
          Transform.rotate(angle: sin(t * pi * 4) * 0.08, child: child),
      child: child,
    );
  }

  /// A hop each time [id] is tapped.
  Widget _bouncing(String id, Widget child) {
    final count = _bounces[id] ?? 0;
    return TweenAnimationBuilder<double>(
      key: ValueKey('$id:$count'),
      tween: Tween(begin: count == 0 ? 1 : 0, end: 1),
      duration: const Duration(milliseconds: 450),
      builder: (context, t, child) => Transform.translate(
        offset: Offset(0, -sin(t * pi) * 24),
        child: Transform.scale(scale: 1 + sin(t * pi) * 0.06, child: child),
      ),
      child: child,
    );
  }

  bool _waistUp(StorySession session, int i) => characterAsset(
    session.page.characters[i].who,
    session.pictureOf(i),
  ).endsWith('yako/values_ramadan_lantern.png');

  Widget _character(StorySession session, int i, double height) {
    final character = session.page.characters[i];
    final asset = characterAsset(character.who, session.pictureOf(i));
    final name = _text(
      'storyName${character.who[0].toUpperCase()}${character.who.substring(1)}',
    );
    return Semantics(
      button: true,
      label: name,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _tapCharacter(i),
        child: _hinting(
          active: session.page.interaction.type == StoryInteractionType.tap,
          child: _bouncing(
            'c${session.index}.$i',
            isPortrait(asset)
                ? _Portrait(
                    asset,
                    key: ValueKey(asset),
                    size: min(height, 230),
                    color: widget.color,
                  )
                : Image.asset(
                    asset,
                    key: ValueKey(asset),
                    // A fixed box: big to tap even before the picture loads.
                    width: height * 0.75,
                    height: height,
                    fit: BoxFit.contain,
                    alignment: Alignment.bottomCenter,
                    excludeFromSemantics: true,
                  ),
          ),
        ),
      ),
    );
  }

  Widget _countObject(
    StorySession session,
    int i,
    StoryPicture object,
    double size,
  ) {
    final counted = session.counted.contains(i);
    final number = counted ? session.counted.toList().indexOf(i) + 1 : null;
    return Semantics(
      button: true,
      label: number == null ? '${i + 1}' : '$number',
      child: GestureDetector(
        key: ValueKey('count$i'),
        onTap: () => _count(i),
        child: _hinting(
          active: !counted,
          child: _bouncing(
            'o${session.index}.$i',
            Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: counted
                    ? const Color(0xFFFFF3B0)
                    : const Color(0x55FFFFFF),
                border: Border.all(
                  color: counted ? const Color(0xFFE8B931) : Colors.white,
                  width: 4,
                ),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Opacity(
                    opacity: counted ? 1 : 0.75,
                    child: StoryPictureView(object, size: size * 0.75),
                  ),
                  if (number != null)
                    PositionedDirectional(
                      top: 0,
                      end: 0,
                      child: CircleAvatar(
                        radius: 16,
                        backgroundColor: widget.color,
                        child: Text(
                          '$number',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _optionCard(StorySession session, StoryOption option, double size) {
    final chosen = identical(session.chosen, option);
    final label = _text(option.label);
    final glow = !session.pageDone && session.wrongChoices > 0 && option.kind;
    return Semantics(
      button: true,
      label: label,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: _wobble == option.id ? 1 : 0),
        duration: const Duration(milliseconds: 400),
        builder: (context, t, child) =>
            Transform.rotate(angle: sin(t * pi * 4) * 0.07, child: child),
        child: _hinting(
          active: !session.pageDone,
          child: AnimatedScale(
            scale: chosen ? 1.1 : 1,
            duration: const Duration(milliseconds: 300),
            curve: Curves.elasticOut,
            child: Material(
              color: chosen
                  ? Color.lerp(Colors.white, widget.color, 0.18)
                  : Colors.white,
              elevation: chosen || glow ? 10 : 3,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(28),
                side: BorderSide(
                  color: chosen || glow
                      ? const Color(0xFFD9A441)
                      : Colors.white,
                  width: 5,
                ),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(28),
                onTap: () => _choose(option),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: StoryPictureView(option.picture, size: size),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _forwardButton(AppLocalizations l10n, StorySession session) {
    if (session.isFinished) {
      return BigRoundButton(
        icon: Icons.replay_rounded,
        label: l10n.playAgainButton,
        color: YakoColors.terracotta,
        size: 96,
        onPressed: _start,
      );
    } else if (session.isLastPage) {
      return const SizedBox.square(dimension: 96);
    } else {
      return AnimatedOpacity(
        opacity: session.pageDone ? 1 : 0.45,
        duration: const Duration(milliseconds: 200),
        child: BigRoundButton(
          // Arrow icons follow the reading direction (mirrored in Arabic).
          icon: Icons.arrow_forward_rounded,
          label: l10n.nextButton,
          color: widget.color,
          size: 96,
          onPressed: _forward,
        ),
      );
    }
  }

  Widget _backButton(AppLocalizations l10n, StorySession session) =>
      session.isFirstPage
      ? const SizedBox.square(dimension: 96)
      : BigRoundButton(
          icon: Icons.arrow_back_rounded,
          label: l10n.backButton,
          color: YakoColors.sea,
          size: 96,
          onPressed: _backward,
        );

  Widget _bottomBar(AppLocalizations l10n, StorySession session) {
    return Row(
      children: [
        _backButton(l10n, session),
        Expanded(
          child: ExcludeSemantics(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < session.pageCount; i++)
                  Container(
                    width: i == session.index ? 22 : 14,
                    height: 14,
                    margin: const EdgeInsets.symmetric(horizontal: 5),
                    decoration: BoxDecoration(
                      color: i <= session.index
                          ? widget.color
                          : const Color(0x33000000),
                      borderRadius: BorderRadius.circular(7),
                    ),
                  ),
              ],
            ),
          ),
        ),
        _forwardButton(l10n, session),
      ],
    );
  }
}

/// Where a new story page slides in from, as a fraction of the page width:
/// 1 is from the right, -1 from the left. Turning forward follows the
/// reading direction; turning back comes from the other side.
double pageSlideFrom({required bool forward, required bool rtl}) =>
    forward != rtl ? 1 : -1;

/// Pictures that only show a character from the chest up.
bool isPortrait(String asset) => asset.contains('/expression_');

/// A chest-up picture in a round frame, so a character in a scene never looks
/// cut in half.
class _Portrait extends StatelessWidget {
  const _Portrait(
    this.asset, {
    super.key,
    required this.size,
    required this.color,
  });

  final String asset;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    padding: const EdgeInsets.all(6),
    decoration: const BoxDecoration(
      color: Colors.white,
      shape: BoxShape.circle,
      boxShadow: [BoxShadow(blurRadius: 8, color: Color(0x44000000))],
    ),
    child: ClipOval(
      child: ColoredBox(
        color: Color.lerp(Colors.white, color, 0.3)!,
        child: Padding(
          padding: EdgeInsets.only(top: size * 0.07),
          child: Image.asset(
            asset,
            fit: BoxFit.contain,
            alignment: Alignment.bottomCenter,
            excludeFromSemantics: true,
          ),
        ),
      ),
    ),
  );
}
