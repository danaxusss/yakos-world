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
import '../../widgets/picture_art.dart';
import '../../widgets/prop_picture.dart';
import '../../widgets/screen_fit.dart';
import '../../widgets/yako_image.dart';
import '../tap_choice/tap_choice_session.dart';
import 'animal_sounds_pack.dart';
import 'hiding.dart';

const Color _zooColor = Color(0xFF4E9A8A);

/// "Who's hiding?" on Discovery Zoo: an animal peeks out of a bush and makes
/// its sound; the child picks it from the cards. Tapping the bush rustles it
/// and the animal peeks out a little more.
class HidingScreen extends StatefulWidget {
  const HidingScreen({super.key, this.pack, this.random});

  /// Injected in tests; the animal sounds pack otherwise.
  final AnimalSoundsPack? pack;
  final Random? random;

  @override
  State<HidingScreen> createState() => _HidingScreenState();
}

class _HidingScreenState extends State<HidingScreen> {
  AnimalSoundsPack? _pack;
  TapChoiceSession<AnimalItem>? _session;
  late Peek _peek;
  YakoPose _yako = YakoPose.listening;
  bool _celebrating = false;
  int _rustles = 0;
  String? _wobble;
  Timer? _timer;

  AppServices get _services => AppServices.of(context);
  String get _lang => Localizations.localeOf(context).languageCode;

  @override
  void initState() {
    super.initState();
    final pack = widget.pack;
    if (pack != null) {
      _pack = pack;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(_start);
      });
    } else {
      AnimalSoundsPack.load().then((p) {
        if (!mounted) return;
        _pack = p;
        setState(_start);
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _say(String text, List<String> clips) =>
      _services.voice.say(Utterance(text, clips: clips), language: _lang);

  String _ui(String key) => 'assets/audio/$_lang/ui/$key.mp3';

  void _start() {
    final band = _services.settings.ageBand;
    _session = TapChoiceSession<AnimalItem>(
      items: _pack!.items,
      totalRounds: _pack!.rounds,
      difficulty: hidingDifficultyFor(band),
      errorless: band.errorless,
      random: widget.random,
    );
    _celebrating = false;
    _newRound();
  }

  void _newRound() {
    _peek = Peek(firstPeekFor(_services.settings.ageBand));
    _rustles = 0;
    _wobble = null;
    _yako = YakoPose.listening;
    _ask();
  }

  void _ask() {
    final session = _session;
    if (session == null || _celebrating) return;
    final l10n = AppLocalizations.of(context);
    final target = session.current.target;
    _say('${l10n.gamesBHidingInstruction} ${target.sound(_lang)}', [
      _ui('gamesBHidingInstruction'),
      _pack!.soundClip(target),
    ]);
  }

  /// The bush rustles, the animal calls again and peeks out a bit more.
  void _rustle() {
    final session = _session!;
    if (session.isSolved) {
      _services.sounds.play(Sfx.giggle);
      setState(() => _rustles++);
      return;
    }
    final target = session.current.target;
    _services.sounds.play(Sfx.whoosh);
    _say(target.sound(_lang), [_pack!.soundClip(target)]);
    setState(() {
      _rustles++;
      _peek.more();
    });
  }

  void _choose(AnimalItem item) {
    final session = _session!;
    final pack = _pack!;
    final l10n = AppLocalizations.of(context);
    final target = session.current.target;
    switch (session.tap(item)) {
      case TapOutcome.correct:
        _services.sounds.play(Sfx.correct);
        _say('${item.word(_lang)}! ${l10n.praiseGreat}', [
          pack.wordClip(_lang, item),
          _ui('praiseGreat'),
        ]);
        setState(() {
          _peek.out();
          _yako = YakoPose.laughing;
        });
        _timer = Timer(const Duration(milliseconds: 2400), _advance);
      case TapOutcome.tryAgain:
        _services.sounds.play(Sfx.tryAgain);
        _say(l10n.tryAgainHint(target.sound(_lang)), [
          _ui('tryAgainHint'),
          pack.soundClip(target),
        ]);
        setState(() {
          _wobble = item.id;
          _peek.more();
          _yako = YakoPose.thinking;
        });
      case TapOutcome.explored:
        // Toddlers: name the animal they chose; the hiding one peeks more.
        _services.sounds.play(Sfx.tap);
        _say('${item.word(_lang)}: ${item.sound(_lang)}', [
          pack.wordClip(_lang, item),
          pack.soundClip(item),
        ]);
        setState(() {
          _wobble = item.id;
          _peek.more();
          _yako = YakoPose.happy;
        });
      case TapOutcome.ignored:
        _services.sounds.play(Sfx.tap);
    }
  }

  void _advance() {
    if (!mounted) return;
    final session = _session!;
    if (session.isFinished) {
      final l10n = AppLocalizations.of(context);
      _say(l10n.celebration, [_ui('celebration')]);
      unawaited(celebrateFinish(context));
      setState(() {
        _celebrating = true;
        _yako = YakoPose.jumping;
      });
      return;
    }
    session.next();
    setState(_newRound);
  }

  /// The answer cards, as big as fits in [area] (no card is cut off).
  Widget _cards(TapChoiceSession<AnimalItem> session, Size area) {
    const gap = 16.0;
    const pad = 8.0;
    final choices = session.current.choices;
    final grid = fitCardGrid(
      count: choices.length,
      area: Size(area.width - 2 * pad, area.height - 2 * pad),
      gap: gap,
      maxSide: _AnimalCard.maxSide,
    );
    final side = max(grid.side, minTouchTarget);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(pad),
        child: Wrap(
          alignment: WrapAlignment.center,
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final item in choices)
              _AnimalCard(
                key: ValueKey(
                  '${session.roundIndex}/${item.id}/'
                  '${_wobble == item.id ? _rustles : 0}',
                ),
                item: item,
                label: item.word(_lang),
                size: side,
                wobble: _wobble == item.id,
                right: session.isSolved && item.id == session.current.target.id,
                onTap: () => _choose(item),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final session = _session;
    return Scaffold(
      backgroundColor: const Color(0xFFE6F2E4),
      body: SafeArea(
        child: session == null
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
                        Expanded(
                          child: Center(child: YakoImage(_yako, height: 90)),
                        ),
                        BigRoundButton(
                          icon: _celebrating
                              ? Icons.replay_rounded
                              : Icons.volume_up_rounded,
                          label: _celebrating
                              ? l10n.playAgainButton
                              : l10n.repeatButton,
                          color: YakoColors.terracotta,
                          onPressed: _celebrating
                              ? () => setState(_start)
                              : _ask,
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, box) {
                        final bush = Bush(
                          key: ValueKey('bush-${session.roundIndex}'),
                          animal: session.current.target.pictureAsset,
                          shown: _peek.shown,
                          out: _peek.isOut,
                          rustles: _rustles,
                          label: l10n.gamesBHidingInstruction,
                          onTap: _rustle,
                        );
                        // A phone held sideways: the bush beside the cards,
                        // so both get the full height.
                        final wide =
                            box.maxHeight < 360 &&
                            box.maxWidth > box.maxHeight * 1.8;
                        final cards = LayoutBuilder(
                          builder: (context, area) =>
                              _cards(session, area.biggest),
                        );
                        return wide
                            ? Row(
                                children: [
                                  Expanded(flex: 3, child: bush),
                                  Expanded(flex: 2, child: cards),
                                ],
                              )
                            : Column(
                                children: [
                                  Expanded(flex: 3, child: bush),
                                  Expanded(flex: 2, child: cards),
                                ],
                              );
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < session.totalRounds; i++)
                          Icon(
                            i < session.finishedRounds.length
                                ? Icons.pets_rounded
                                : Icons.pets_outlined,
                            size: 36,
                            color: _zooColor,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

/// A leafy bush with an animal behind it. Only the top [shown] part of the
/// animal shows; it slides up when more shows, and jumps out when found.
class Bush extends StatelessWidget {
  const Bush({
    super.key,
    required this.animal,
    required this.shown,
    required this.out,
    required this.rustles,
    required this.label,
    required this.onTap,
  });

  final String animal;
  final double shown;
  final bool out;
  final int rustles;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final duration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 450);
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: LayoutBuilder(
          builder: (context, c) {
            // Leaves headroom so the whole animal fits when it jumps out.
            final size = min(c.maxHeight * 0.66, c.maxWidth * 0.6);
            final bushHeight = size * 0.55;
            // The animal stands behind the bush: the top [shown] part of it
            // shows above the bush's top edge.
            final peeking = bushHeight + (0.85 * shown - 1) * size;
            // Out, at 1.1x scale, its head must stay inside the box.
            final jumped = max(
              peeking,
              min(bushHeight * 0.9, c.maxHeight - size * 1.06),
            );
            return Stack(
              alignment: Alignment.bottomCenter,
              clipBehavior: Clip.none,
              children: [
                AnimatedPositioned(
                  duration: duration,
                  // Elastic only on the scale: an elastic jump overshoots
                  // past the top.
                  curve: Curves.easeOutBack,
                  bottom: out ? jumped : peeking,
                  width: size,
                  height: size,
                  child: AnimatedScale(
                    scale: out ? 1.1 : 1,
                    duration: duration,
                    curve: Curves.elasticOut,
                    child: PictureArt(
                      animal,
                      size: size,
                      fallback: Icons.pets_rounded,
                    ),
                  ),
                ),
                Positioned(
                  bottom: 0,
                  width: size * 1.4,
                  height: bushHeight,
                  child: TweenAnimationBuilder<double>(
                    key: ValueKey(rustles),
                    tween: Tween(begin: rustles == 0 ? 1 : 0, end: 1),
                    duration: duration,
                    builder: (context, t, child) => Transform.rotate(
                      angle: sin(t * pi * 4) * 0.05 * (1 - t),
                      alignment: Alignment.bottomCenter,
                      child: child,
                    ),
                    child: PropPicture(
                      asset: propPath('bush'),
                      fallback: const _BushPainter(),
                      fit: BoxFit.fill,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Round leaves in three greens. A drawn placeholder for a painted bush.
class _BushPainter extends CustomPainter {
  const _BushPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const greens = [Color(0xFF3E8E4E), Color(0xFF55A85F), Color(0xFF6FBF6A)];
    final w = size.width;
    final h = size.height;
    final blobs = [
      (0.18, 0.62, 0.22),
      (0.82, 0.62, 0.22),
      (0.35, 0.42, 0.26),
      (0.65, 0.42, 0.26),
      (0.5, 0.35, 0.28),
      (0.5, 0.75, 0.3),
      (0.25, 0.85, 0.22),
      (0.75, 0.85, 0.22),
    ];
    for (var i = 0; i < blobs.length; i++) {
      final (x, y, r) = blobs[i];
      canvas.drawCircle(
        Offset(x * w, y * h),
        r * min(w, h * 1.6),
        Paint()..color = greens[i % greens.length],
      );
    }
    canvas.drawRect(
      Rect.fromLTWH(0, h * 0.8, w, h * 0.2),
      Paint()..color = greens.first,
    );
  }

  @override
  bool shouldRepaint(_BushPainter old) => false;
}

/// A big animal card: bounces when it is the hiding animal, wobbles
/// otherwise.
class _AnimalCard extends StatelessWidget {
  const _AnimalCard({
    super.key,
    required this.item,
    required this.label,
    required this.wobble,
    required this.right,
    required this.onTap,
    this.size = maxSide,
  });

  /// Card size when there is room (a 96 px picture inside).
  static const double maxSide = 116;

  final double size;
  final AnimalItem item;
  final String label;
  final bool wobble;
  final bool right;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: wobble ? 0 : 1, end: 1),
        duration: const Duration(milliseconds: 450),
        builder: (context, t, child) => Transform.rotate(
          angle: sin(t * pi * 4) * 0.12 * (1 - t),
          child: child,
        ),
        child: AnimatedScale(
          scale: right ? 1.15 : 1,
          duration: const Duration(milliseconds: 300),
          curve: Curves.elasticOut,
          child: Material(
            color: right ? const Color(0xFFFFF3C4) : Colors.white,
            elevation: 3,
            borderRadius: BorderRadius.circular(24),
            child: InkWell(
              borderRadius: BorderRadius.circular(24),
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: PictureArt(
                  item.pictureAsset,
                  size: size - 20,
                  fallback: Icons.pets_rounded,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
