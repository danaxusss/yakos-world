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
import '../../widgets/prop_picture.dart';
import '../../widgets/yako_image.dart';
import '../picture_choice/picture.dart';
import '../picture_choice/picture_game.dart' show colorName, shapeName;
import 'sort_it.dart';

/// "Sort it" on Logic Forest (ages 3–6): drag each thing into the basket of
/// the same colour or the same shape. Tapping a thing, then a basket, works
/// too.
class SortItScreen extends StatefulWidget {
  const SortItScreen({super.key, this.random});

  final Random? random;

  @override
  State<SortItScreen> createState() => _SortItScreenState();
}

class _SortItScreenState extends State<SortItScreen> {
  SortSession? _session;
  String _sessionId = '';
  YakoPose _yako = YakoPose.listening;
  bool _celebrating = false;
  SortItem? _selected;
  final Map<int, int> _wobbles = {};
  Timer? _next;

  AppServices get _services => AppServices.of(context);
  String get _lang => Localizations.localeOf(context).languageCode;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_session == null) {
      _start();
    }
  }

  @override
  void dispose() {
    _next?.cancel();
    super.dispose();
  }

  void _start() {
    final band = _services.settings.ageBand;
    _sessionId = DateTime.now().microsecondsSinceEpoch.toString();
    _session = SortSession(
      itemCount: switch (band) {
        AgeBand.littleExplorers => 4,
        AgeBand.curiousMinds => 4,
        _ => 6,
      },
      errorless: band.errorless,
      random: widget.random,
    );
    _celebrating = false;
    _selected = null;
    _wobbles.clear();
    _yako = YakoPose.listening;
    // Speak once the first frame is up, so the locale is ready.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _ask();
    });
  }

  void _say(String text, List<String> clips) =>
      _services.voice.say(Utterance(text, clips: clips), language: _lang);

  String _ui(String key) => 'assets/audio/$_lang/ui/$key.mp3';

  static String _cap(String s) => s[0].toUpperCase() + s.substring(1);

  (String, String) _instruction(AppLocalizations l10n) =>
      switch (_session!.current.rule) {
        SortRule.color => (l10n.sortItByColor, 'sortItByColor'),
        SortRule.shape => (l10n.sortItByShape, 'sortItByShape'),
      };

  void _ask() {
    if (_session == null || _celebrating) return;
    final (text, key) = _instruction(AppLocalizations.of(context));
    _say(text, [_ui(key)]);
  }

  /// The name that matters this round: the colour or the shape.
  (String, String) _nameOf(AppLocalizations l10n, Picture picture) =>
      switch (_session!.current.rule) {
        SortRule.color => (
          colorName(l10n, picture.color),
          _ui('color${_cap(picture.color.name)}'),
        ),
        SortRule.shape => (
          shapeName(l10n, picture.shape),
          _ui('shape${_cap(picture.shape.name)}'),
        ),
      };

  String _basketName(AppLocalizations l10n, Basket basket) =>
      basket.color != null
      ? colorName(l10n, basket.color!)
      : shapeName(l10n, basket.shape!);

  String _basketClip(Basket basket) => basket.color != null
      ? _ui('color${_cap(basket.color!.name)}')
      : _ui('shape${_cap(basket.shape!.name)}');

  void _pickUp(SortItem item) {
    final l10n = AppLocalizations.of(context);
    _services.sounds.play(Sfx.tap);
    final (name, clip) = _nameOf(l10n, item.picture);
    _say(name, [clip]);
    setState(() => _selected = item);
  }

  void _tapBasket(Basket basket) {
    final selected = _selected;
    if (selected != null) {
      _drop(selected, basket);
      return;
    }
    final l10n = AppLocalizations.of(context);
    _services.sounds.play(Sfx.tap);
    _say(_basketName(l10n, basket), [_basketClip(basket)]);
  }

  void _drop(SortItem item, Basket basket) {
    final session = _session!;
    final round = session.current;
    final l10n = AppLocalizations.of(context);
    switch (session.drop(item, basket)) {
      case SortOutcome.sorted:
        unawaited(
          _services.db.recordAttempt(
            profileId: _services.settings.activeProfile?.id,
            skillId: 'logic.sort.${round.rule.name}',
            sessionId: _sessionId,
            correct: !round.missed.contains(item.id),
          ),
        );
        _services.sounds.play(Sfx.correct);
        if (round.isDone) {
          _say(l10n.praiseGreat, [_ui('praiseGreat')]);
          _next = Timer(const Duration(milliseconds: 1800), _advance);
        } else {
          final (name, clip) = _nameOf(l10n, item.picture);
          _say(name, [clip]);
        }
        setState(() {
          _selected = null;
          _yako = round.isDone ? YakoPose.laughing : YakoPose.happy;
        });
      case SortOutcome.tryAgain:
        _services.sounds.play(Sfx.tryAgain);
        final (name, clip) = _nameOf(l10n, item.picture);
        final (text, key) = _instruction(l10n);
        _say('$name! $text', [clip, _ui(key)]);
        setState(() {
          _selected = null;
          _wobbles[item.id] = (_wobbles[item.id] ?? 0) + 1;
          _yako = YakoPose.tryAgain;
        });
      case SortOutcome.explored:
        final (name, clip) = _nameOf(l10n, item.picture);
        _say(name, [clip]);
        setState(() {
          _selected = null;
          _wobbles[item.id] = (_wobbles[item.id] ?? 0) + 1;
          _yako = YakoPose.listening;
        });
      case SortOutcome.ignored:
        break;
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
      _yako = YakoPose.listening;
    });
    _ask();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final session = _session!;
    final round = session.current;
    return Scaffold(
      backgroundColor: const Color(0xFFEFF3E0),
      body: SafeArea(
        child: Column(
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
                  Expanded(child: Center(child: YakoImage(_yako, height: 100))),
                  if (!_celebrating)
                    BigRoundButton(
                      icon: Icons.volume_up_rounded,
                      label: l10n.repeatButton,
                      color: YakoColors.terracotta,
                      onPressed: _ask,
                    ),
                ],
              ),
            ),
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
            else ...[
              Expanded(
                flex: 2,
                child: Center(
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      for (final item in round.waiting)
                        _Thing(
                          key: ValueKey('${session.roundIndex}/${item.id}'),
                          item: item,
                          label: _nameOf(l10n, item.picture).$1,
                          selected: _selected?.id == item.id,
                          wobbles: _wobbles[item.id] ?? 0,
                          onTap: () => _pickUp(item),
                          onDragStarted: () => _pickUp(item),
                        ),
                    ],
                  ),
                ),
              ),
              Expanded(
                flex: 3,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Row(
                    children: [
                      for (final basket in round.baskets)
                        Expanded(
                          child: _BasketView(
                            basket: basket,
                            label: l10n.sortItBasket(_basketName(l10n, basket)),
                            items: [
                              for (final item in round.items)
                                if (round.placed[item.id] == basket) item,
                            ],
                            onTap: () => _tapBasket(basket),
                            onDrop: (item) => _drop(item, basket),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < session.totalRounds; i++)
                    Icon(
                      i < session.finishedRounds
                          ? Icons.shopping_basket_rounded
                          : Icons.shopping_basket_outlined,
                      size: 36,
                      color: const Color(0xFF7A8B3C),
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

/// A thing to sort: drag it, or tap it to pick it up.
class _Thing extends StatefulWidget {
  const _Thing({
    super.key,
    required this.item,
    required this.label,
    required this.selected,
    required this.wobbles,
    required this.onTap,
    required this.onDragStarted,
  });

  static const double size = 96;

  final SortItem item;
  final String label;
  final bool selected;
  final int wobbles;
  final VoidCallback onTap;
  final VoidCallback onDragStarted;

  @override
  State<_Thing> createState() => _ThingState();
}

class _ThingState extends State<_Thing> with SingleTickerProviderStateMixin {
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 400),
  );

  @override
  void didUpdateWidget(_Thing old) {
    super.didUpdateWidget(old);
    if (widget.wobbles != old.wobbles) _shake.forward(from: 0);
  }

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  Widget _card({double elevation = 3}) => Material(
    color: Colors.white,
    elevation: elevation,
    borderRadius: BorderRadius.circular(22),
    child: Container(
      width: _Thing.size,
      height: _Thing.size,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        border: widget.selected
            ? Border.all(color: YakoColors.terracotta, width: 5)
            : null,
      ),
      child: PictureView(widget.item.picture),
    ),
  );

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
          child: Draggable<SortItem>(
            data: widget.item,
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

/// A basket: shows its colour or shape on the front, glows while a thing is
/// dragged over it, and holds what was sorted into it.
/// A woven basket stretched to its space, with room inside for the sign and
/// the sorted things.
class _BasketFrame extends StatelessWidget {
  const _BasketFrame({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: minTouchTarget),
    child: LayoutBuilder(
      builder: (context, box) => PropPicture(
        asset: propPath('basket'),
        fallback: const _BasketPainter(),
        fit: BoxFit.fill,
        child: Padding(
          // Below the rim and inside the curved sides.
          padding: EdgeInsets.fromLTRB(
            box.maxWidth * 0.12,
            box.maxHeight * 0.36,
            box.maxWidth * 0.12,
            box.maxHeight * 0.06,
          ),
          child: child,
        ),
      ),
    ),
  );
}

/// A plain basket, if the picture is missing.
class _BasketPainter extends CustomPainter {
  const _BasketPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final body = RRect.fromRectAndCorners(
      (Offset.zero & size).deflate(3),
      topLeft: const Radius.circular(12),
      topRight: const Radius.circular(12),
      bottomLeft: const Radius.circular(40),
      bottomRight: const Radius.circular(40),
    );
    canvas.drawRRect(body, Paint()..color = const Color(0xFFE9D3A3));
    canvas.drawRRect(
      body,
      Paint()
        ..color = const Color(0xFF9B6B3A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5,
    );
  }

  @override
  bool shouldRepaint(_BasketPainter old) => false;
}

class _BasketView extends StatelessWidget {
  const _BasketView({
    required this.basket,
    required this.label,
    required this.items,
    required this.onTap,
    required this.onDrop,
  });

  final Basket basket;
  final String label;
  final List<SortItem> items;
  final VoidCallback onTap;
  final void Function(SortItem item) onDrop;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: DragTarget<SortItem>(
        onAcceptWithDetails: (details) => onDrop(details.data),
        builder: (context, candidates, _) {
          final hovering = candidates.isNotEmpty;
          return Semantics(
            button: true,
            label: label,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onTap,
              child: AnimatedScale(
                scale: hovering ? 1.05 : 1,
                duration: const Duration(milliseconds: 150),
                child: _BasketFrame(
                  child: LayoutBuilder(
                    builder: (context, box) {
                      final sign = SizedBox.square(
                        dimension: 64,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFFDF5),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(5),
                            child: CustomPaint(painter: _BasketSign(basket)),
                          ),
                        ),
                      );
                      final sorted = [
                        for (final item in items)
                          SizedBox.square(
                            dimension: 44,
                            child: PictureView(item.picture),
                          ),
                      ];
                      // A short basket (a phone held sideways): the sign at
                      // the start and the sorted things beside it, scaled
                      // down to stay inside the basket.
                      if (box.maxHeight < 64 + 6 + 44) {
                        return Row(
                          children: [
                            FittedBox(child: sign),
                            const SizedBox(width: 6),
                            Expanded(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  spacing: 4,
                                  children: sorted,
                                ),
                              ),
                            ),
                          ],
                        );
                      }
                      return Column(
                        children: [
                          sign,
                          const SizedBox(height: 6),
                          Expanded(
                            child: Wrap(
                              alignment: WrapAlignment.center,
                              spacing: 4,
                              runSpacing: 4,
                              children: sorted,
                            ),
                          ),
                        ],
                      );
                    },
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

/// The basket's sign: a blob of its colour, or the outline of its shape.
class _BasketSign extends CustomPainter {
  _BasketSign(this.basket);

  final Basket basket;

  @override
  void paint(Canvas canvas, Size size) {
    final box = Offset.zero & size;
    final color = basket.color;
    if (color != null) {
      canvas.drawPath(
        shapePath(PictureShape.circle, box),
        Paint()..color = color.color,
      );
      return;
    }
    final path = shapePath(basket.shape!, box);
    canvas.drawPath(path, Paint()..color = Colors.white);
    canvas.drawPath(
      path,
      Paint()
        ..color = YakoColors.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_BasketSign old) => old.basket != basket;
}
