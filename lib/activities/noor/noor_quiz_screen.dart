import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../app/app_services.dart';
import '../../app/theme.dart';
import '../../audio/voice.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../rewards/celebration.dart';
import '../../widgets/answer_feedback.dart';
import '../../widgets/big_round_button.dart';
import '../../widgets/picture_art.dart';
import '../../widgets/prop_picture.dart';
import '../../widgets/round_progress.dart';
import '../../widgets/screen_fit.dart';
import '../../widgets/yako_image.dart';
import '../tap_choice/tap_choice_session.dart';
import 'noor_quiz.dart';
import 'surah_screens.dart' show noorGreen;

/// Placeholder pictures for Noor Garden picture packs until the
/// illustrator's art arrives. Icons only: no prophet and no person praying is
/// ever drawn.
const Map<String, IconData> noorQuizPictures = {
  // Five pillars.
  'shahada': Icons.record_voice_over_rounded,
  'salah': Icons.mosque_rounded,
  'zakat': Icons.volunteer_activism_rounded,
  'sawm': Icons.nightlight_round,
  'hajj': Icons.luggage_rounded,
  // Ramadan and Eid.
  'suhoor': Icons.breakfast_dining_rounded,
  'iftar': Icons.local_drink_rounded,
  'family': Icons.family_restroom_rounded,
  'sweets': Icons.cookie_rounded,
  'lantern': Icons.light_rounded,
  'giving': Icons.volunteer_activism_rounded,
  'djellaba': Icons.checkroom_rounded,
  'dua': Icons.front_hand_rounded,
  // Allah's creation.
  'sun': Icons.wb_sunny_rounded,
  'moon': Icons.dark_mode_rounded,
  'stars': Icons.star_rounded,
  'rain': Icons.water_drop_rounded,
  'trees': Icons.park_rounded,
  'flowers': Icons.local_florist_rounded,
  'animals': Icons.pets_rounded,
  'water': Icons.waves_rounded,
  // The beautiful names of Allah: the name itself is shown in Arabic.
  'beautiful_name': Icons.auto_awesome_rounded,
};

/// Illustrated pictures by picture key (`assets/pictures/noor/v2/`); keys
/// without one keep Yako's values picture or the icon above.
const Map<String, String> noorQuizArt = {
  'shahada': 'assets/pictures/noor/v2/pillar_shahada.png',
  'salah': 'assets/pictures/noor/v2/pillar_salah.png',
  'zakat': 'assets/pictures/noor/v2/pillar_zakat.png',
  'sawm': 'assets/pictures/noor/v2/pillar_sawm.png',
  'hajj': 'assets/pictures/noor/v2/pillar_hajj.png',
  'suhoor': 'assets/pictures/noor/v2/ramadan_suhoor.png',
  'iftar': 'assets/pictures/noor/v2/ramadan_iftar.png',
  'lantern': 'assets/pictures/noor/v2/ramadan_lantern.png',
  'giving': 'assets/pictures/noor/v2/zakat_al_fitr.png',
  'family': 'assets/pictures/noor/v2/eid_visit.png',
  'sweets': 'assets/pictures/noor/v2/eid_sweets.png',
  'djellaba': 'assets/pictures/values/scene_djellaba.png',
  'sun': 'assets/pictures/noor/v2/creation_sun.png',
  'moon': 'assets/pictures/noor/v2/creation_moon.png',
  'stars': 'assets/pictures/noor/v2/creation_stars.png',
  'rain': 'assets/pictures/noor/v2/creation_rain.png',
  'trees': 'assets/pictures/noor/v2/creation_trees.png',
  'flowers': 'assets/pictures/noor/v2/creation_flowers.png',
  'animals': 'assets/pictures/noor/v2/creation_animals.png',
  'water': 'assets/pictures/noor/v2/creation_water.png',
};

/// A Noor Garden picture game filled from a JSON pack: in quiz mode Yako
/// asks a question and the child taps the matching picture (the tap-choice
/// session); in discover mode the child taps every picture to discover it.
class NoorQuizScreen extends StatefulWidget {
  const NoorQuizScreen({
    super.key,
    required this.assetPath,
    required this.instructionKey,
    required this.instruction,
    this.doneKey,
    this.done,
    this.pack,
    this.random,
  });

  final String assetPath;

  /// ARB key of the spoken instruction; its clip is `ui/<key>.mp3`.
  final String instructionKey;
  final String Function(AppLocalizations l10n) instruction;

  /// Said when every picture is discovered (discover mode).
  final String? doneKey;
  final String Function(AppLocalizations l10n)? done;

  final NoorQuizPack? pack;
  final Random? random;

  @override
  State<NoorQuizScreen> createState() => _NoorQuizScreenState();
}

class _NoorQuizScreenState extends State<NoorQuizScreen> {
  NoorQuizPack? _pack;
  TapChoiceSession<NoorQuizItem>? _quiz;
  DiscoverSession? _discover;
  YakoPose _yako = YakoPose.listening;
  String? _explored;
  String? _wobble;
  int _wobbles = 0;

  /// The picture Yako is showing in his own values pose, if any.
  NoorQuizItem? _shown;

  AppServices get _services => AppServices.of(context);
  String get _lang => Localizations.localeOf(context).languageCode;
  String _ui(String key) => 'assets/audio/$_lang/ui/$key.mp3';

  @override
  void initState() {
    super.initState();
    final pack = widget.pack;
    if (pack != null) {
      _pack = pack;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _start();
      });
    } else {
      NoorQuizPack.load(widget.assetPath).then((p) {
        if (!mounted) return;
        _pack = p;
        _start();
      });
    }
  }

  void _say(String text, List<String> clips) =>
      _services.voice.say(Utterance(text, clips: clips), language: _lang);

  void _start() {
    final pack = _pack!;
    final l10n = AppLocalizations.of(context);
    setState(() {
      _yako = YakoPose.listening;
      _explored = null;
      _wobble = null;
      _shown = null;
      if (pack.mode == NoorQuizMode.discover) {
        _discover = DiscoverSession([...pack.items]..shuffle(widget.random));
      } else {
        _quiz = TapChoiceSession<NoorQuizItem>(
          items: pack.items,
          totalRounds: pack.rounds,
          errorless: _services.settings.ageBand.errorless,
          random: widget.random,
        );
      }
    });
    final instruction = widget.instruction(l10n);
    final quiz = _quiz;
    if (pack.mode == NoorQuizMode.quiz && quiz != null) {
      final target = quiz.current.target;
      _say('$instruction ${target.questionText(_lang)}', [
        _ui(widget.instructionKey),
        pack.questionClip(_lang, target),
      ]);
    } else {
      _say(instruction, [_ui(widget.instructionKey)]);
    }
  }

  void _ask() {
    final target = _quiz!.current.target;
    _say(target.questionText(_lang), [_pack!.questionClip(_lang, target)]);
  }

  void _tellFact(NoorQuizItem item, {String? extra, String? extraKey}) {
    _say(
      extra == null ? item.factText(_lang) : '${item.factText(_lang)} $extra',
      [_pack!.factClip(_lang, item), if (extraKey != null) _ui(extraKey)],
    );
  }

  void _tapQuiz(NoorQuizItem item) {
    final session = _quiz!;
    final l10n = AppLocalizations.of(context);
    switch (session.tap(item)) {
      case TapOutcome.correct:
        final done = session.isFinished;
        _tellFact(
          item,
          extra: done ? l10n.celebration : null,
          extraKey: done ? 'celebration' : null,
        );
        _yako = done ? YakoPose.jumping : YakoPose.happy;
        _shown = item.yako == null ? null : item;
        _explored = null;
        if (done) unawaited(celebrateFinish(context));
      case TapOutcome.tryAgain:
        _yako = YakoPose.thinking;
        _wobble = item.id;
        _wobbles++;
        _ask();
      case TapOutcome.explored:
        // Toddler mode: the tapped picture says what it is.
        _explored = item.id;
        _tellFact(item);
      case TapOutcome.ignored:
        return;
    }
    setState(() {});
  }

  void _tapDiscover(NoorQuizItem item) {
    final session = _discover!;
    if (session.isFinished) {
      _tellFact(item);
      return;
    }
    final isNew = session.tap(item);
    if (session.isFinished && isNew) {
      final done = widget.done?.call(AppLocalizations.of(context));
      _tellFact(item, extra: done, extraKey: widget.doneKey);
      _yako = YakoPose.jumping;
      unawaited(celebrateFinish(context));
    } else {
      _tellFact(item);
      // Seeing a friend again is still a happy moment, never a puzzled one.
      _yako = YakoPose.happy;
    }
    _shown = item.yako == null ? null : item;
    _explored = item.id;
    setState(() {});
  }

  void _next() {
    setState(() {
      _quiz!.next();
      _yako = YakoPose.listening;
      _explored = null;
      _wobble = null;
      _shown = null;
    });
    _ask();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final pack = _pack;
    final ready =
        pack != null &&
        (pack.mode == NoorQuizMode.quiz ? _quiz != null : _discover != null);
    return Scaffold(
      backgroundColor: Color.lerp(YakoColors.sand, noorGreen, 0.1),
      body: SafeArea(
        child: !ready
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        BigRoundButton(
                          icon: Icons.home_rounded,
                          label: l10n.homeButton,
                          color: YakoColors.olive,
                          onPressed: () {
                            _services.voice.stop();
                            Navigator.of(context).pop();
                          },
                        ),
                        Expanded(child: Center(child: _yakoView())),
                        _actionButton(l10n, pack),
                      ],
                    ),
                  ),
                  if (pack.mode == NoorQuizMode.quiz)
                    _questionCard(_quiz!)
                  else
                    _FoundStars(
                      found: _discover!.foundCount,
                      total: _discover!.items.length,
                      label: l10n.noorFoundCount(
                        _discover!.foundCount,
                        _discover!.items.length,
                      ),
                    ),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, box) {
                        // Every card fits on screen, so a toddler can find
                        // them all without discovering that it scrolls.
                        const gap = 20.0;
                        const pad = 16.0;
                        final grid = fitCardGrid(
                          count: pack.mode == NoorQuizMode.quiz
                              ? _quiz!.current.choices.length
                              : _discover!.items.length,
                          area: Size(
                            box.maxWidth - 2 * pad,
                            box.maxHeight - 2 * pad,
                          ),
                          gap: gap,
                          maxSide: _PictureCard.maxSide,
                        );
                        final side = max(grid.side, minTouchTarget);
                        return Center(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.all(pad),
                            child: SizedBox(
                              // Keeps the grid's columns, so 8 cards make
                              // two even rows.
                              width:
                                  grid.columns * side +
                                  (grid.columns - 1) * gap +
                                  1,
                              child: Wrap(
                                alignment: WrapAlignment.center,
                                spacing: gap,
                                runSpacing: gap,
                                children: pack.mode == NoorQuizMode.quiz
                                    ? _quizCards(_quiz!, side)
                                    : _discoverCards(_discover!, side),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _yakoView() {
    final shown = _shown;
    // On a short screen Yako is no taller than the buttons beside him.
    final short = isShortScreen(context);
    if (shown != null) {
      return Image.asset(
        shown.yakoAsset!,
        key: ValueKey(shown.id),
        height: short ? 88 : 140,
        excludeFromSemantics: true,
      );
    }
    return YakoImage(_yako, height: short ? 88 : 130);
  }

  Widget _questionCard(TapChoiceSession<NoorQuizItem> session) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 24),
    child: Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: _ask,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            session.current.target.questionText(_lang),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 24),
          ),
        ),
      ),
    ),
  );

  List<Widget> _quizCards(
    TapChoiceSession<NoorQuizItem> session,
    double size,
  ) => [
    for (final item in session.current.choices)
      _PictureCard(
        key: ValueKey('${session.roundIndex}-${item.id}'),
        item: item,
        label: item.nameText(_lang),
        highlighted:
            (session.isSolved && item.id == session.current.target.id) ||
            _explored == item.id,
        right: session.isSolved && item.id == session.current.target.id,
        wobble: _wobble == item.id ? _wobbles : 0,
        size: size,
        onTap: () => _tapQuiz(item),
      ),
  ];

  List<Widget> _discoverCards(DiscoverSession session, double size) => [
    for (final item in session.items)
      _PictureCard(
        key: ValueKey(item.id),
        item: item,
        label: item.nameText(_lang),
        hidden: !session.isFound(item),
        highlighted: _explored == item.id,
        right: _explored == item.id,
        size: size,
        onTap: () => _tapDiscover(item),
      ),
  ];

  Widget _actionButton(AppLocalizations l10n, NoorQuizPack pack) {
    final quiz = _quiz;
    final finished = pack.mode == NoorQuizMode.quiz
        ? quiz!.isFinished
        : _discover!.isFinished;
    if (finished) {
      return BigRoundButton(
        icon: Icons.replay_rounded,
        label: l10n.playAgainButton,
        color: YakoColors.terracotta,
        onPressed: _start,
      );
    }
    if (pack.mode == NoorQuizMode.quiz && quiz!.isSolved) {
      // Toddlers have to find the way on by themselves: it breathes.
      return Pulse(
        active: _services.settings.ageBand.errorless,
        child: BigRoundButton(
          icon: Icons.arrow_forward_rounded,
          label: l10n.nextButton,
          color: noorGreen,
          onPressed: _next,
        ),
      );
    }
    return BigRoundButton(
      icon: Icons.volume_up_rounded,
      label: l10n.repeatButton,
      color: YakoColors.terracotta,
      onPressed: pack.mode == NoorQuizMode.quiz
          ? _ask
          : () => _say(widget.instruction(l10n), [_ui(widget.instructionKey)]),
    );
  }
}

/// How many pictures were discovered, as a row of stars.
class _FoundStars extends StatelessWidget {
  const _FoundStars({
    required this.found,
    required this.total,
    required this.label,
  });

  final int found;
  final int total;
  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    child: RoundProgress(
      total: total,
      done: found,
      size: 36,
      color: const Color(0xFFE8B931),
    ),
  );
}

/// A big picture card: Yako's values picture or an icon, with its name. In
/// discover mode it starts as a closed gift that opens when tapped.
class _PictureCard extends StatelessWidget {
  const _PictureCard({
    super.key,
    required this.item,
    required this.label,
    required this.highlighted,
    required this.onTap,
    this.hidden = false,
    this.right = false,
    this.wobble = 0,
    this.size = maxSide,
  });

  /// Card size when there is room.
  static const double maxSide = 180;

  /// Below this size the name is left out so the picture stays big (it is
  /// still read out and given to screen readers).
  static const double labelMinSide = 130;

  final double size;
  final NoorQuizItem item;
  final String label;
  final bool highlighted;
  final bool hidden;

  /// The right answer (or a newly found picture): bounce and tick.
  final bool right;

  /// Changes on every "try again" so the card wobbles each time.
  final int wobble;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final yako = noorQuizArt[item.picture] ?? item.yakoAsset;
    final withLabel = size >= labelMinSide;
    // Room left for the picture: padding, and the name when shown.
    final art = withLabel ? size - 70 : size - 24;
    final picture = hidden
        ? PictureArt(
            propPath('gift_box'),
            key: const ValueKey('hidden'),
            size: art * 0.92,
            fallback: Icons.card_giftcard_rounded,
            fallbackColor: YakoColors.terracotta,
          )
        : item.display != null
        ? SizedBox(
            key: const ValueKey('display'),
            width: size - 24,
            height: art,
            child: FittedBox(
              child: Text(
                item.display!,
                textDirection: TextDirection.rtl,
                style: const TextStyle(
                  fontFamily: 'NotoNaskhArabic',
                  fontSize: 48,
                  height: 1.6,
                  color: noorGreen,
                ),
              ),
            ),
          )
        : yako != null
        ? Image.asset(
            yako,
            key: const ValueKey('yako'),
            height: art,
            excludeFromSemantics: true,
          )
        : Icon(
            noorQuizPictures[item.picture] ?? Icons.help_rounded,
            key: const ValueKey('icon'),
            size: art * 0.87,
            color: noorGreen,
          );
    return Semantics(
      button: true,
      label: label,
      child: AnswerFeedback(
        correct: right,
        wrongs: wobble,
        child: AnimatedScale(
          scale: highlighted && !right ? 1.06 : 1,
          duration: const Duration(milliseconds: 250),
          child: Material(
            color: highlighted ? const Color(0xFFDDF0E3) : Colors.white,
            borderRadius: BorderRadius.circular(28),
            elevation: highlighted ? 8 : 3,
            child: InkWell(
              borderRadius: BorderRadius.circular(28),
              onTap: onTap,
              child: Container(
                width: size,
                constraints: BoxConstraints(minHeight: size),
                padding: const EdgeInsets.all(12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 350),
                      transitionBuilder: (child, animation) =>
                          ScaleTransition(scale: animation, child: child),
                      child: picture,
                    ),
                    // An Arabic name already shown big is not written twice.
                    if (withLabel && (hidden || label != item.display)) ...[
                      const SizedBox(height: 8),
                      ExcludeSemantics(
                        child: Text(
                          hidden ? '?' : label,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 18),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
