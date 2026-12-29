import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../app/app_services.dart';
import '../../app/theme.dart';
import '../../audio/sounds.dart';
import '../../audio/voice.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../profiles/age_band.dart';
import '../../rewards/celebration.dart';
import '../../widgets/big_round_button.dart';
import '../../widgets/emoji_picture.dart';
import '../../widgets/picture_art.dart';
import '../../widgets/yako_image.dart';
import '../../widgets/round_progress.dart';
import 'lam_word.dart';
import 'picture_sort.dart';
import '../../widgets/grow_to_fit.dart';
import '../../widgets/game_frame.dart';

/// Baskets, things and rounds for each age band: two baskets for little
/// ones, all four for the oldest.
({int baskets, int things, int rounds}) pictureSortSizeFor(AgeBand band) =>
    switch (band) {
      AgeBand.littleExplorers => (baskets: 2, things: 4, rounds: 2),
      AgeBand.curiousMinds => (baskets: 2, things: 4, rounds: 3),
      AgeBand.youngLearners => (baskets: 3, things: 6, rounds: 3),
      AgeBand.brightStars => (baskets: 4, things: 8, rounds: 3),
    };

/// Picture-sort template: drag each picture into its basket (or tap the
/// picture, then the basket). Filled by a [PictureSortPack], for example
/// "Where do I live?" on Discovery Zoo.
class PictureSortScreen extends StatefulWidget {
  const PictureSortScreen({
    super.key,
    required this.assetPath,
    required this.instructionKey,
    required this.instruction,
    this.hintKey,
    this.hint,
    this.size,
    this.progressIcon = Icons.pets_rounded,
    this.color = const Color(0xFF4E9A8A),
    this.pack,
    this.random,
  });

  final String assetPath;

  /// What Yako asks, and its ARB key (clip `ui/<key>.mp3`).
  final String instructionKey;
  final String Function(AppLocalizations l10n) instruction;

  /// Said after a wrong basket; the instruction again if not set.
  final String? hintKey;
  final String Function(AppLocalizations l10n)? hint;

  /// Baskets, things and rounds; [pictureSortSizeFor] the age band if null.
  final ({int baskets, int things, int rounds})? size;
  final IconData progressIcon;
  final Color color;

  /// Injected in tests; loaded from [assetPath] otherwise.
  final PictureSortPack? pack;
  final Random? random;

  @override
  State<PictureSortScreen> createState() => _PictureSortScreenState();
}

class _PictureSortScreenState extends State<PictureSortScreen> {
  PictureSortPack? _pack;
  PictureSortSession? _session;
  String _sessionId = '';
  YakoPose _yako = YakoPose.listening;
  bool _celebrating = false;
  SortThing? _selected;
  String? _hintBasket;
  final Map<String, int> _wobbles = {};
  Timer? _next;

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
      PictureSortPack.load(widget.assetPath).then((p) {
        if (!mounted) return;
        _pack = p;
        setState(_start);
      });
    }
  }

  @override
  void dispose() {
    _next?.cancel();
    super.dispose();
  }

  void _start() {
    final band = _services.settings.ageBand;
    final size = widget.size ?? pictureSortSizeFor(band);
    _sessionId = DateTime.now().microsecondsSinceEpoch.toString();
    _session = PictureSortSession(
      pack: _pack!,
      totalRounds: size.rounds,
      basketCount: size.baskets,
      thingCount: size.things,
      errorless: band.errorless,
      random: widget.random,
    );
    _celebrating = false;
    _selected = null;
    _hintBasket = null;
    _wobbles.clear();
    _yako = YakoPose.listening;
    _ask();
  }

  void _say(String text, List<String> clips) =>
      _services.voice.say(Utterance(text, clips: clips), language: _lang);

  String _ui(String key) => 'assets/audio/$_lang/ui/$key.mp3';

  void _ask() {
    if (_session == null || _celebrating) return;
    final l10n = AppLocalizations.of(context);
    _say(widget.instruction(l10n), [_ui(widget.instructionKey)]);
  }

  void _sayThing(SortThing thing) =>
      _say(thing.word(_lang), [_pack!.thingClip(_lang, thing)]);

  void _sayBasket(SortBasket basket) =>
      _say(basket.word(_lang), [_pack!.basketClip(_lang, basket)]);

  void _pickUp(SortThing thing) {
    _services.sounds.play(Sfx.tap);
    _sayThing(thing);
    setState(() => _selected = thing);
  }

  void _tapBasket(SortBasket basket) {
    final selected = _selected;
    if (selected != null) {
      _drop(selected, basket);
      return;
    }
    _services.sounds.play(Sfx.tap);
    _sayBasket(basket);
  }

  void _drop(SortThing thing, SortBasket basket) {
    final session = _session!;
    final round = session.current;
    final l10n = AppLocalizations.of(context);
    switch (session.drop(thing, basket)) {
      case SortOutcome.sorted:
        unawaited(
          _services.db.recordAttempt(
            profileId: _services.settings.activeProfile?.id,
            skillId: '${_pack!.skill}.${thing.basket}',
            sessionId: _sessionId,
            correct: !round.missed.contains(thing.id),
          ),
        );
        _services.sounds.play(Sfx.correct);
        if (round.isDone) {
          _say(l10n.praiseGreat, [_ui('praiseGreat')]);
          _next = Timer(const Duration(milliseconds: 1800), _advance);
        } else {
          _sayBasket(basket);
        }
        setState(() {
          _selected = null;
          _hintBasket = null;
          _yako = round.isDone ? YakoPose.laughing : YakoPose.happy;
        });
      case SortOutcome.tryAgain:
        _services.sounds.play(Sfx.tryAgain);
        final hint = (widget.hint ?? widget.instruction)(l10n);
        _say('${thing.word(_lang)}? $hint', [
          _pack!.thingClip(_lang, thing),
          _ui(widget.hintKey ?? widget.instructionKey),
        ]);
        setState(() {
          _selected = null;
          _wobbles[thing.id] = (_wobbles[thing.id] ?? 0) + 1;
          // After two tries, its basket glows.
          if (_wobbles[thing.id]! >= 2) _hintBasket = thing.basket;
          _yako = YakoPose.thinking;
        });
      case SortOutcome.explored:
        // Toddlers: name it and show where it lives. Never a "wrong".
        _services.sounds.play(Sfx.tap);
        _sayThing(thing);
        setState(() {
          _selected = null;
          _wobbles[thing.id] = (_wobbles[thing.id] ?? 0) + 1;
          _hintBasket = thing.basket;
          _yako = YakoPose.listening;
        });
      case SortOutcome.ignored:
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
    setState(() {
      _wobbles.clear();
      _hintBasket = null;
      _yako = YakoPose.listening;
    });
    _ask();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final session = _session;
    return Scaffold(
      backgroundColor: Color.lerp(YakoColors.sand, widget.color, 0.12),
      body: SafeArea(
        child: session == null
            ? const Center(child: CircularProgressIndicator())
            : GameFrame(
                topBar: [
                  BigRoundButton(
                    icon: Icons.home_rounded,
                    label: l10n.homeButton,
                    color: YakoColors.olive,
                    onPressed: () {
                      _services.voice.stop();
                      Navigator.of(context).pop();
                    },
                  ),
                  Expanded(child: Center(child: YakoImage(_yako, height: 100))),
                  if (!_celebrating)
                    BigRoundButton(
                      icon: Icons.volume_up_rounded,
                      label: l10n.repeatButton,
                      color: YakoColors.terracotta,
                      onPressed: _ask,
                    ),
                ],
                children: [
                  if (_celebrating)
                    Expanded(
                      child: Center(
                        child: BigRoundButton(
                          icon: Icons.replay_rounded,
                          label: l10n.playAgainButton,
                          size: 140,
                          onPressed: () => setState(_start),
                        ),
                      ),
                    )
                  else
                    Expanded(child: _board(session)),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: RoundProgress(
                      total: session.totalRounds,
                      done: session.finishedRounds,
                      icon: widget.progressIcon,
                      size: 36,
                      color: widget.color,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  /// The things above their baskets, or beside them on a short screen (a
  /// phone held sideways), where both keep the full height.
  Widget _board(PictureSortSession session) => LayoutBuilder(
    builder: (context, box) {
      if (box.maxHeight >= 300) {
        return Column(
          children: [
            Expanded(flex: _pack!.showsWords ? 3 : 2, child: _things(session)),
            Expanded(flex: 3, child: _baskets(session)),
          ],
        );
      }
      final columns = (session.current.things.length / 2).ceil();
      return Row(
        children: [
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: SizedBox(
                width: columns * 122 + 24,
                child: _things(session),
              ),
            ),
          ),
          Expanded(child: _baskets(session)),
        ],
      );
    },
  );

  Widget _things(PictureSortSession session) => GrowToFit(
    padding: const EdgeInsets.symmetric(horizontal: 12),
    child: Wrap(
      alignment: WrapAlignment.center,
      spacing: 12,
      runSpacing: 12,
      children: [
        for (final thing in session.current.waiting)
          SortThingCard(
            key: ValueKey('${session.roundIndex}/${thing.id}'),
            thing: thing,
            label: thing.word(_lang),
            written: _pack!.showsWords
                ? withoutTashkeel(thing.word(_lang))
                : null,
            selected: _selected?.id == thing.id,
            wobbles: _wobbles[thing.id] ?? 0,
            onTap: () => _pickUp(thing),
            onDragStarted: () => _pickUp(thing),
          ),
      ],
    ),
  );

  Widget _baskets(PictureSortSession session) => Padding(
    padding: const EdgeInsets.fromLTRB(10, 0, 10, 12),
    child: Row(
      children: [
        for (final basket in session.current.baskets)
          Expanded(
            child: _BasketView(
              basket: basket,
              label: basket.word(_lang),
              glow: _hintBasket == basket.id,
              things: session.current.inBasket(basket),
              language: _lang,
              onTap: () => _tapBasket(basket),
              onDrop: (thing) => _drop(thing, basket),
            ),
          ),
      ],
    ),
  );
}

/// Draws a thing: its picture, or its emoji placeholder.
class SortThingPicture extends StatelessWidget {
  const SortThingPicture(this.thing, {super.key, required this.size});

  final SortThing thing;
  final double size;

  @override
  Widget build(BuildContext context) {
    final emoji = thing.emoji;
    if (emoji != null) {
      return EmojiPicture(emoji, size: size);
    }
    return PictureArt(thing.picture, size: size, fallback: Icons.pets_rounded);
  }
}

/// A thing to sort: drag it, or tap it to pick it up. Wobbles when it hops
/// back from another basket.
class SortThingCard extends StatefulWidget {
  const SortThingCard({
    super.key,
    required this.thing,
    required this.label,
    this.written,
    required this.selected,
    required this.wobbles,
    required this.onTap,
    required this.onDragStarted,
  });

  static const double size = 96;

  final SortThing thing;
  final String label;

  /// The word written under the picture, if any.
  final String? written;
  final bool selected;
  final int wobbles;
  final VoidCallback onTap;
  final VoidCallback onDragStarted;

  @override
  State<SortThingCard> createState() => _SortThingCardState();
}

class _SortThingCardState extends State<SortThingCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 400),
  );

  @override
  void didUpdateWidget(SortThingCard old) {
    super.didUpdateWidget(old);
    if (widget.wobbles != old.wobbles) _shake.forward(from: 0);
  }

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  Widget _card({double elevation = 3}) {
    final written = widget.written;
    return Material(
      color: Colors.white,
      elevation: elevation,
      borderRadius: BorderRadius.circular(22),
      child: Container(
        width: written == null ? SortThingCard.size : 108,
        height: written == null ? SortThingCard.size : 112,
        padding: EdgeInsets.all(written == null ? 10 : 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          border: widget.selected
              ? Border.all(color: YakoColors.terracotta, width: 5)
              : null,
        ),
        child: written == null
            ? SortThingPicture(widget.thing, size: 76)
            : Column(
                children: [
                  Expanded(
                    child: FittedBox(
                      child: SortThingPicture(widget.thing, size: 56),
                    ),
                  ),
                  SizedBox(
                    height: 40,
                    child: ExcludeSemantics(child: LamWord(written)),
                  ),
                ],
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: widget.selected,
      label: widget.label,
      child: AnimatedBuilder(
        animation: _shake,
        builder: (context, child) => Transform.rotate(
          angle: sin(_shake.value * pi * 4) * 0.12 * (1 - _shake.value),
          child: child,
        ),
        child: AnimatedScale(
          scale: widget.selected ? 1.12 : 1,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutBack,
          child: Draggable<SortThing>(
            data: widget.thing,
            onDragStarted: widget.onDragStarted,
            feedback: _card(elevation: 10),
            childWhenDragging: Opacity(opacity: 0.3, child: _card()),
            child: GestureDetector(onTap: widget.onTap, child: _card()),
          ),
        ),
      ),
    );
  }
}

/// A basket: the home's picture on top, glowing while a thing is dragged
/// over it (or as a hint), holding what was sorted into it.
class _BasketView extends StatelessWidget {
  const _BasketView({
    required this.basket,
    required this.label,
    required this.glow,
    required this.things,
    required this.language,
    required this.onTap,
    required this.onDrop,
  });

  final SortBasket basket;
  final String label;
  final bool glow;
  final List<SortThing> things;
  final String language;
  final VoidCallback onTap;
  final void Function(SortThing thing) onDrop;

  @override
  Widget build(BuildContext context) {
    final color = Color(basket.color);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: DragTarget<SortThing>(
        onAcceptWithDetails: (details) => onDrop(details.data),
        builder: (context, candidates, _) {
          final lit = candidates.isNotEmpty || glow;
          return Semantics(
            button: true,
            label: label,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onTap,
              child: AnimatedScale(
                scale: lit ? 1.04 : 1,
                duration: const Duration(milliseconds: 200),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  constraints: const BoxConstraints(minHeight: minTouchTarget),
                  decoration: BoxDecoration(
                    color: lit ? Color.lerp(color, Colors.white, 0.35) : color,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(
                      color: lit ? const Color(0xFFD9A441) : Colors.white,
                      width: lit ? 8 : 4,
                    ),
                  ),
                  padding: const EdgeInsets.all(8),
                  child: LayoutBuilder(
                    builder: (context, box) => Column(
                      children: [
                        ExcludeSemantics(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: _BasketPicture(
                              basket,
                              size: (box.maxHeight * 0.42).clamp(56.0, 130.0),
                            ),
                          ),
                        ),
                        Expanded(
                          child: SingleChildScrollView(
                            child: Wrap(
                              alignment: WrapAlignment.center,
                              spacing: 4,
                              runSpacing: 4,
                              children: [
                                for (final t in things)
                                  if (basket.lam case final lam?)
                                    _SortedWord(t.word(language), lam)
                                  else
                                    SortThingPicture(
                                      t,
                                      size: (box.maxHeight * 0.26).clamp(
                                        44.0,
                                        76.0,
                                      ),
                                    ),
                              ],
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
        },
      ),
    );
  }
}

/// A sorted word with its tashkeel, showing how its lam sounds.
class _SortedWord extends StatelessWidget {
  const _SortedWord(this.word, this.lam);

  final String word;
  final Lam lam;

  @override
  Widget build(BuildContext context) => Container(
    height: 48,
    padding: const EdgeInsets.symmetric(horizontal: 10),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
    ),
    child: LamWord(word, lam: lam),
  );
}

/// A basket's badge: its picture, or its emoji if there is none.
class _BasketPicture extends StatelessWidget {
  const _BasketPicture(this.basket, {required this.size});

  final SortBasket basket;
  final double size;

  @override
  Widget build(BuildContext context) {
    final emoji = EmojiPicture(basket.emoji, size: size);
    final picture = basket.picture;
    if (picture == null) return emoji;
    return Image.asset(
      picture,
      width: size,
      height: size,
      fit: BoxFit.contain,
      errorBuilder: (_, _, _) => emoji,
    );
  }
}
