import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../app/app_services.dart';
import '../../app/theme.dart';
import '../../audio/sounds.dart';
import '../../audio/voice.dart';
import '../../characters/friends.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../rewards/celebration.dart';
import '../../widgets/friend_game_bar.dart';
import '../../widgets/motion_prefs.dart';
import '../../widgets/screen_fit.dart';
import 'dots.dart';
import '../../widgets/game_frame.dart';

const Color _dotColor = YakoColors.terracotta;

/// The dots game on Letter Garden: Kiki asks for a letter; the child puts
/// one, two or three dots above or below the bare shape to make it.
class DotsScreen extends StatefulWidget {
  const DotsScreen({super.key, this.random, this.rounds, this.pack});

  final Random? random;
  final int? rounds;

  /// For tests; loaded from the content folder when null.
  final DotsPack? pack;

  @override
  State<DotsScreen> createState() => _DotsScreenState();
}

class _DotsScreenState extends State<DotsScreen> {
  bool _loading = false;
  DotsPack? _pack;
  DotsSession? _session;
  String _sessionId = '';
  FriendReaction _reaction = FriendReaction.hello;
  bool _celebrating = false;

  /// The card picked by a tap, waiting for a place.
  int? _selected;

  /// The dots now on the letter; they fall off again when they are wrong.
  ({int dots, DotPlace place})? _placed;
  int _wobble = 0;
  Timer? _timer;

  AppServices get _services => AppServices.of(context);

  // The game teaches Arabic letters, so it always speaks Arabic.
  static const String _lang = 'ar';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loading) return;
    _loading = true;
    unawaited(_load());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final pack = widget.pack ?? await DotsPack.load(_lang);
    if (!mounted) return;
    _pack = pack;
    setState(_start);
  }

  void _start() {
    _sessionId = DateTime.now().microsecondsSinceEpoch.toString();
    _session = DotsSession(
      pack: _pack!,
      band: _services.settings.ageBand,
      totalRounds: widget.rounds,
      random: widget.random,
    );
    _celebrating = false;
    _placed = null;
    _selected = null;
    _reaction = _reaction.next(YakoMotion.wave);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _ask();
    });
  }

  void _say(String text, List<String> clips) =>
      _services.voice.say(Utterance(text, clips: clips), language: _lang);

  String _ui(String key) => 'assets/audio/$_lang/ui/$key.mp3';
  String _name(DottedLetter letter) =>
      'assets/audio/$_lang/letter_match/${letter.id}.mp3';

  void _ask() {
    final session = _session;
    if (session == null || _celebrating) return;
    final l10n = AppLocalizations.of(context);
    _say(l10n.dotsGameInstruction(session.target.name), [
      _ui('dotsGameInstruction'),
      _name(session.target),
    ]);
  }

  void _react(YakoMotion motion) => _reaction = _reaction.next(motion);

  void _tapCard(int dots) {
    final session = _session!;
    if (session.isSolved) return;
    if (session.guided) {
      _place(dots, session.target.place);
      return;
    }
    _services.sounds.play(Sfx.tap);
    setState(() => _selected = dots);
  }

  void _tapPlace(DotPlace place) {
    final dots = _selected;
    if (_session!.isSolved) return;
    if (dots == null) {
      // No dots picked yet: Kiki nods towards the cards.
      _services.sounds.play(Sfx.tap);
      setState(() => _react(YakoMotion.encourage));
      return;
    }
    _place(dots, place);
  }

  void _place(int dots, DotPlace place) {
    final session = _session!;
    final l10n = AppLocalizations.of(context);
    final outcome = session.place(dots, place);
    if (outcome == DotsOutcome.ignored) return;
    _timer?.cancel();
    _placed = (dots: dots, place: place);
    _selected = null;
    if (outcome == DotsOutcome.made) {
      _services.sounds.play(Sfx.correct);
      unawaited(
        _services.db.recordAttempt(
          profileId: _services.settings.activeProfile?.id,
          skillId: _pack!.skillId(session.target),
          sessionId: _sessionId,
          correct: session.firstTry,
        ),
      );
      _say('${l10n.praiseGreat} ${session.target.name}', [
        _ui('praiseGreat'),
        _name(session.target),
      ]);
      setState(() => _react(YakoMotion.celebrate));
      _timer = Timer(const Duration(milliseconds: 2600), _advance);
      return;
    }
    _services.sounds.play(Sfx.tryAgain);
    final other = session.madeInstead;
    // "This is ta. Add the dots to make tha."
    _say(
      [
        if (other != null) '${l10n.dotsGameMadeOther(other.name)}.',
        l10n.dotsGameInstruction(session.target.name),
      ].join(' '),
      [
        if (other != null) ...[_ui('dotsGameMadeOther'), _name(other)],
        _ui('dotsGameInstruction'),
        _name(session.target),
      ],
    );
    setState(() {
      _wobble++;
      _react(YakoMotion.encourage);
    });
    // Another real letter stays a little longer, so the child can see it.
    _timer = Timer(Duration(milliseconds: other == null ? 900 : 1900), () {
      if (mounted) setState(() => _placed = null);
    });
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
        _react(YakoMotion.celebrate);
      });
      return;
    }
    setState(() {
      session.next();
      _placed = null;
      _react(YakoMotion.idle);
    });
    _ask();
  }

  @override
  Widget build(BuildContext context) {
    final session = _session;
    final short = isShortScreen(context);
    return Scaffold(
      backgroundColor: const Color(0xFFE3F0E6),
      body: DecoratedBox(
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/pictures/scenes/meadow.jpg'),
            fit: BoxFit.cover,
            // Paler, so the letter and the stars stand out.
            colorFilter: ColorFilter.mode(Color(0x80FFFFFF), BlendMode.srcATop),
          ),
        ),
        child: SafeArea(
          child: GameFrame.friend(
            friendBar: FriendGameBar(
              friend: Friend.kiki,
              reaction: _reaction,
              onRepeat: _celebrating || session == null ? null : _ask,
            ),
            children: [
              Expanded(
                child: session == null
                    ? const SizedBox.shrink()
                    : _celebrating
                    ? PlayAgainButton(onPressed: () => setState(_start))
                    : _play(session, short),
              ),
              if (session != null)
                RoundStars(
                  total: session.rounds.length,
                  earned: session.finishedRounds,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _play(DotsSession session, bool short) {
    final model = _ModelCard(
      glyph: session.showsModel ? session.target.glyph : null,
      size: short || MediaQuery.sizeOf(context).width < 600 ? 88 : 112,
      onTap: _ask,
    );
    final board = Container(
      margin: EdgeInsets.symmetric(horizontal: short ? 8 : 16, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFCF4),
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: const Color(0xFFD8CBB0), width: 3),
      ),
      child: _Board(
        key: ValueKey('board${session.roundIndex}'),
        session: session,
        placed: _placed,
        wobble: _wobble,
        ready: _selected != null,
        onTapPlace: _tapPlace,
        onDrop: _place,
      ),
    );
    Widget cards(double size) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final dots in const [1, 2, 3])
          Padding(
            padding: const EdgeInsets.all(6),
            child: DotCard(
              dots: dots,
              size: size,
              selected: _selected == dots,
              onTap: () => _tapCard(dots),
            ),
          ),
      ],
    );
    if (short) {
      return Row(
        children: [
          const SizedBox(width: 12),
          model,
          Expanded(child: board),
          cards(80),
          const SizedBox(width: 6),
        ],
      );
    }
    return Column(
      children: [
        Expanded(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Stack(
                children: [
                  Positioned.fill(child: board),
                  PositionedDirectional(top: 16, start: 28, child: model),
                ],
              ),
            ),
          ),
        ),
        LayoutBuilder(
          builder: (context, c) =>
              cards(((c.maxWidth - 48) / 3).clamp(72, 136).toDouble()),
        ),
        const SizedBox(height: 12),
      ],
    );
  }
}

/// The letter to make: shown to ages 3–4 and as help; otherwise a speaker
/// that says it again.
class _ModelCard extends StatelessWidget {
  const _ModelCard({
    required this.glyph,
    required this.size,
    required this.onTap,
  });

  final String? glyph;
  final double size;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final glyph = this.glyph;
    return Semantics(
      button: true,
      label: glyph ?? AppLocalizations.of(context).repeatButton,
      excludeSemantics: true,
      child: Material(
        color: const Color(0xFFFFF3D6),
        borderRadius: BorderRadius.circular(24),
        elevation: 3,
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: onTap,
          child: SizedBox.square(
            dimension: size,
            child: Center(
              child: glyph == null
                  ? Icon(
                      Icons.hearing_rounded,
                      size: size * 0.55,
                      color: YakoColors.sea,
                    )
                  : Text(
                      glyph,
                      key: const ValueKey('model'),
                      textScaler: TextScaler.noScaling,
                      style: TextStyle(
                        fontFamily: 'NotoNaskhArabic',
                        fontSize: size * 0.62,
                        height: 1.5,
                        color: YakoColors.ink,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A card with one, two or three dots: tap it, or drag it onto the letter.
class DotCard extends StatelessWidget {
  const DotCard({
    super.key,
    required this.dots,
    required this.size,
    required this.selected,
    required this.onTap,
  });

  final int dots;
  final double size;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final picture = CustomPaint(
      size: Size.square(size),
      painter: _DotsPainter(dots, size * 0.13),
    );
    return Semantics(
      button: true,
      selected: selected,
      label: AppLocalizations.of(context).dotsGameChip(dots),
      child: Draggable<int>(
        data: dots,
        feedback: picture,
        childWhenDragging: SizedBox.square(dimension: size),
        child: AnimatedScale(
          scale: selected ? 1.08 : 1,
          duration: const Duration(milliseconds: 150),
          child: Material(
            color: Colors.white,
            elevation: selected ? 8 : 3,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
              side: BorderSide(
                color: selected ? _dotColor : const Color(0xFFD8CBB0),
                width: selected ? 5 : 2,
              ),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(24),
              onTap: onTap,
              child: picture,
            ),
          ),
        ),
      ),
    );
  }
}

/// The big bare letter. Its upper half takes dots above, its lower half
/// dots below; dashed rings show where they go.
class _Board extends StatefulWidget {
  const _Board({
    super.key,
    required this.session,
    required this.placed,
    required this.wobble,
    required this.ready,
    required this.onTapPlace,
    required this.onDrop,
  });

  final DotsSession session;
  final ({int dots, DotPlace place})? placed;
  final int wobble;

  /// A card is picked: the rings light up.
  final bool ready;
  final ValueChanged<DotPlace> onTapPlace;
  final void Function(int dots, DotPlace place) onDrop;

  @override
  State<_Board> createState() => _BoardState();
}

class _BoardState extends State<_Board> with SingleTickerProviderStateMixin {
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 450),
  );

  @override
  void didUpdateWidget(_Board old) {
    super.didUpdateWidget(old);
    if (widget.wobble != old.wobble && !reduceMotionOf(context)) {
      _shake.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = widget.session;
    final l10n = AppLocalizations.of(context);
    return LayoutBuilder(
      builder: (context, c) {
        final size = c.biggest;
        final layout = DotsLayout(session.shape, size);
        final split =
            (layout.anchor(DotPlace.above).dy +
                layout.anchor(DotPlace.below).dy) /
            2;
        Widget half(DotPlace place) => Semantics(
          button: true,
          label: place == DotPlace.above
              ? l10n.dotsGameAbove
              : l10n.dotsGameBelow,
          child: DragTarget<int>(
            key: ValueKey(place),
            onAcceptWithDetails: (d) => widget.onDrop(d.data, place),
            builder: (context, candidates, _) => GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => widget.onTapPlace(place),
              child: const SizedBox.expand(),
            ),
          ),
        );
        final placed = widget.placed;
        return Stack(
          children: [
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _shake,
                builder: (context, child) => Transform.translate(
                  offset: Offset(
                    sin(_shake.value * pi * 6) * 10 * (1 - _shake.value),
                    0,
                  ),
                  child: child,
                ),
                child: AnimatedScale(
                  scale: session.isSolved ? 1.08 : 1,
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOutBack,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _BoardPainter(
                            layout: layout,
                            rings: placed == null ? session.places : const [],
                            ready: widget.ready,
                          ),
                        ),
                      ),
                      if (placed != null)
                        Positioned.fromRect(
                          rect: Rect.fromCircle(
                            center: layout.anchor(placed.place),
                            radius: layout.ring,
                          ),
                          child: TweenAnimationBuilder<double>(
                            key: ValueKey(placed),
                            tween: Tween(begin: 0.4, end: 1),
                            duration: const Duration(milliseconds: 250),
                            curve: Curves.easeOutBack,
                            builder: (context, t, child) =>
                                Transform.scale(scale: t, child: child),
                            child: CustomPaint(
                              key: const ValueKey('placed'),
                              painter: _DotsPainter(
                                placed.dots,
                                layout.dotRadius,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            if (session.guided)
              Positioned.fill(child: half(session.target.place))
            else ...[
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                height: split,
                child: half(DotPlace.above),
              ),
              Positioned(
                left: 0,
                right: 0,
                top: split,
                bottom: 0,
                child: half(DotPlace.below),
              ),
            ],
          ],
        );
      },
    );
  }
}

/// Where a bare letter and its dots sit on a board of a given size.
class DotsLayout {
  factory DotsLayout(DotShape shape, Size size) {
    // Room for the rings above and below, or for a tail under the line (0.29);
    // the widest letter is 1.1 wide.
    const ring = _ring + 0.03;
    final up = shape.above.y + ring;
    final down = max(0.36, ring - shape.below.y);
    final em = min(size.height / (up + down), size.width / 1.3);
    final text = TextPainter(
      text: TextSpan(
        text: shape.base,
        style: TextStyle(
          fontFamily: 'NotoNaskhArabic',
          fontSize: em,
          color: YakoColors.ink,
        ),
      ),
      textDirection: TextDirection.rtl,
    )..layout();
    final baseline = size.height / 2 + em * (up - down) / 2;
    return DotsLayout._(
      shape,
      em,
      text,
      Offset((size.width - text.width) / 2, baseline),
    );
  }

  DotsLayout._(this.shape, this.em, this.text, this.origin);

  static const double _ring = 0.17;

  final DotShape shape;

  /// The font size.
  final double em;
  final TextPainter text;

  /// The glyph's origin on the baseline.
  final Offset origin;

  double get ring => em * _ring;

  /// A little bigger than the font's own dots, because dots are the lesson.
  double get dotRadius => em * 0.075;

  Offset anchor(DotPlace place) {
    final p = shape.anchor(place);
    return origin + Offset(p.x * em, -p.y * em);
  }

  void paintLetter(Canvas canvas) {
    final ascent = text.computeDistanceToActualBaseline(
      TextBaseline.alphabetic,
    );
    text.paint(canvas, origin - Offset(0, ascent));
  }
}

class _BoardPainter extends CustomPainter {
  const _BoardPainter({
    required this.layout,
    required this.rings,
    required this.ready,
  });

  final DotsLayout layout;
  final List<DotPlace> rings;
  final bool ready;

  @override
  void paint(Canvas canvas, Size size) {
    layout.paintLetter(canvas);
    for (final place in rings) {
      final rect = Rect.fromCircle(
        center: layout.anchor(place),
        radius: layout.ring,
      );
      canvas.drawOval(
        rect,
        Paint()..color = _dotColor.withValues(alpha: ready ? 0.28 : 0.12),
      );
      final line = Paint()
        ..color = _dotColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = ready ? 5 : 3
        ..strokeCap = StrokeCap.round;
      const dashes = 14;
      for (var i = 0; i < dashes; i++) {
        canvas.drawArc(rect, i * 2 * pi / dashes, pi / dashes, false, line);
      }
    }
  }

  @override
  bool shouldRepaint(_BoardPainter old) =>
      old.layout.em != layout.em ||
      old.layout.origin != layout.origin ||
      old.layout.shape != layout.shape ||
      old.rings.length != rings.length ||
      old.ready != ready;
}

/// One dot, two side by side, or three in a triangle, drawn as the slanted
/// squares of Naskh writing, in the middle of the canvas.
class _DotsPainter extends CustomPainter {
  const _DotsPainter(this.dots, this.radius);

  final int dots;

  /// Half the diagonal of a dot.
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final step = radius * 1.12;
    final offsets = switch (dots) {
      1 => const [Offset.zero],
      2 => [Offset(-step, 0), Offset(step, 0)],
      _ => [
        Offset(0, -step * 0.85),
        Offset(-step, step * 0.85),
        Offset(step, step * 0.85),
      ],
    };
    // A small diamond with a thick round outline gives soft corners.
    final paint = Paint()
      ..color = _dotColor
      ..style = PaintingStyle.fill;
    final edge = Paint()
      ..color = _dotColor
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = radius * 0.4;
    final r = radius * 0.75;
    for (final offset in offsets) {
      final c = center + offset;
      final path = Path()
        ..moveTo(c.dx, c.dy - r)
        ..lineTo(c.dx + r, c.dy)
        ..lineTo(c.dx, c.dy + r)
        ..lineTo(c.dx - r, c.dy)
        ..close();
      canvas
        ..drawPath(path, paint)
        ..drawPath(path, edge);
    }
  }

  @override
  bool shouldRepaint(_DotsPainter old) =>
      old.dots != dots || old.radius != radius;
}
