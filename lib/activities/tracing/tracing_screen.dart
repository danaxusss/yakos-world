import 'dart:async';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../app/app_services.dart';
import '../../app/theme.dart';
import '../../audio/voice.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../widgets/big_round_button.dart';
import '../../widgets/smooth_path.dart';
import '../../widgets/yako_image.dart';
import 'tracing.dart';
import '../../rewards/celebration.dart';

/// Reusable tracing screen: plays every item of a tracing pack in order.
/// The child drags a glowing bead along each stroke with a finger.
class TracingScreen extends StatefulWidget {
  const TracingScreen({
    super.key,
    required this.packName,
    required this.skillPrefix,
    this.fontFamily = 'Andika',
    this.audioFolder = 'tracing',
    this.rounds,
  });

  /// Items per sitting. `null` plays the whole pack. When set, play starts at
  /// the first item whose skill is not mastered yet, so long packs (a whole
  /// alphabet) progress over several days.
  final int? rounds;

  /// File name under `assets/content/tracing/`, without `.json`.
  final String packName;

  /// Progress id prefix, e.g. `math.trace` → `math.trace.3`.
  final String skillPrefix;
  final String fontFamily;
  final String audioFolder;

  @override
  State<TracingScreen> createState() => _TracingScreenState();
}

class _TracingScreenState extends State<TracingScreen> {
  TracePack? _pack;
  List<int> _order = const [];
  int _index = 0;
  TraceSession? _session;
  String _sessionId = '';
  YakoPose _yako = YakoPose.curious;
  bool _finished = false;
  Timer? _next;

  AppServices get _services => AppServices.of(context);
  String get _lang => Localizations.localeOf(context).languageCode;

  @override
  void initState() {
    super.initState();
    TracePack.load(widget.packName).then((pack) {
      if (!mounted) return;
      _pack = pack;
      unawaited(_restart());
    });
  }

  @override
  void dispose() {
    _next?.cancel();
    super.dispose();
  }

  void _say(String text, List<String> clips) =>
      _services.voice.say(Utterance(text, clips: clips), language: _lang);

  String _ui(String key) => 'assets/audio/$_lang/ui/$key.mp3';

  Future<int> _firstUnmastered() async {
    final items = _pack!.items;
    final profileId = _services.settings.activeProfile?.id;
    for (var i = 0; i < items.length; i++) {
      final mastered = await _services.db.isSkillMastered(
        '${widget.skillPrefix}.${items[i].id}',
        profileId: profileId,
      );
      if (!mastered) return i;
    }
    return -1;
  }

  Future<void> _restart() async {
    final first = widget.rounds == null ? 0 : await _firstUnmastered();
    if (!mounted) return;
    _order = pickTraceRound(
      _pack!.items.length,
      rounds: widget.rounds,
      firstUnmastered: first,
    );
    _sessionId = DateTime.now().microsecondsSinceEpoch.toString();
    _index = 0;
    _finished = false;
    _load();
    final l10n = AppLocalizations.of(context);
    _say(l10n.tracingInstruction, [_ui('tracingInstruction')]);
  }

  void _load() {
    setState(() {
      _session = TraceSession(
        _pack!.items[_order[_index]],
        tolerance: toleranceFor(_services.settings.ageBand),
      );
      _yako = YakoPose.curious;
    });
  }

  void _onStrokeDone() {
    final session = _session!;
    if (!session.isDone) {
      setState(() => _yako = YakoPose.happy);
      return;
    }
    final item = session.item;
    final l10n = AppLocalizations.of(context);
    unawaited(
      _services.db.recordAttempt(
        profileId: _services.settings.activeProfile?.id,
        skillId: '${widget.skillPrefix}.${item.id}',
        sessionId: _sessionId,
        correct: true,
      ),
    );
    final last = _index == _order.length - 1;
    _say('${item.say}! ${last ? l10n.celebration : l10n.praiseGreat}', [
      'assets/audio/$_lang/${widget.audioFolder}/${item.id}.mp3',
      _ui(last ? 'celebration' : 'praiseGreat'),
    ]);
    if (last) unawaited(celebrateFinish(context));
    setState(() => _yako = last ? YakoPose.jumping : YakoPose.laughing);
    _next = Timer(const Duration(milliseconds: 1800), () {
      if (!mounted) return;
      if (last) {
        setState(() => _finished = true);
      } else {
        _index++;
        _load();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final session = _session;
    return Scaffold(
      body: SafeArea(
        child: session == null
            ? const SizedBox.expand()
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
                          child: Center(child: YakoImage(_yako, height: 120)),
                        ),
                        BigRoundButton(
                          icon: _finished
                              ? Icons.replay_rounded
                              : Icons.volume_up_rounded,
                          label: _finished
                              ? l10n.playAgainButton
                              : l10n.repeatButton,
                          color: YakoColors.terracotta,
                          onPressed: _finished
                              ? () => unawaited(_restart())
                              : () => _say(l10n.tracingInstruction, [
                                  _ui('tracingInstruction'),
                                ]),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Center(
                        child: AspectRatio(
                          aspectRatio: 1,
                          child: TracingPad(
                            key: ValueKey('$_index-$_sessionId'),
                            session: session,
                            fontFamily: widget.fontFamily,
                            onStrokeDone: _onStrokeDone,
                          ),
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

/// The drawing area: a faint glyph, dotted strokes, a bead to follow, and the
/// traced line in colour.
class TracingPad extends StatefulWidget {
  const TracingPad({
    super.key,
    required this.session,
    required this.onStrokeDone,
    this.fontFamily = 'Andika',
  });

  final TraceSession session;
  final VoidCallback onStrokeDone;
  final String fontFamily;

  @override
  State<TracingPad> createState() => _TracingPadState();
}

class _TracingPadState extends State<TracingPad>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  /// The real letter in [TracingPad.fontFamily], drawn faintly under the
  /// path and solid once the letter is finished.
  TextPainter? _faintGlyph;
  TextPainter? _solidGlyph;

  /// Painted bounds of the glyph in its [TextPainter]'s coordinates.
  Rect? _glyphInk;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_faintGlyph == null) unawaited(_prepareGlyph());
  }

  TextPainter _glyphPainter(Color color, TextDirection direction) =>
      TextPainter(
        text: TextSpan(
          text: widget.session.item.glyph,
          style: TextStyle(
            fontFamily: widget.fontFamily,
            fontSize: _glyphFontSize,
            height: 1.4,
            color: color,
          ),
        ),
        textDirection: direction,
      )..layout();

  static const double _glyphFontSize = 200;

  Future<void> _prepareGlyph() async {
    final direction = Directionality.of(context);
    final faint = _glyphPainter(const Color(0x66B49B72), direction);
    final solid = _glyphPainter(
      YakoColors.sea.withValues(alpha: 0.9),
      direction,
    );
    _faintGlyph = faint;
    _solidGlyph = solid;
    final ink = await _measureInk(_glyphPainter(Colors.black, direction));
    if (!mounted) return;
    setState(() => _glyphInk = ink);
  }

  /// Renders [tp] off screen and finds the box of its painted pixels, so the
  /// glyph can be lined up with the strokes whatever the font's metrics.
  static Future<Rect?> _measureInk(TextPainter tp) async {
    final w = tp.width.ceil() + 2;
    final h = tp.height.ceil() + 2;
    if (w <= 2 || h <= 2) return null;
    final recorder = ui.PictureRecorder();
    tp.paint(Canvas(recorder), const Offset(1, 1));
    final picture = recorder.endRecording();
    final image = await picture.toImage(w, h);
    picture.dispose();
    final data = await image.toByteData();
    image.dispose();
    tp.dispose();
    if (data == null) return null;
    var l = w, t = h, r = -1, b = -1;
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        if (data.getUint8((y * w + x) * 4 + 3) > 24) {
          if (x < l) l = x;
          if (x > r) r = x;
          if (y < t) t = y;
          if (y > b) b = y;
        }
      }
    }
    if (r < 0) return null;
    // Pixels l..r (inclusive) were painted 1 px in from the edge.
    return Rect.fromLTRB(l - 1.0, t - 1.0, r.toDouble(), b.toDouble());
  }

  @override
  void dispose() {
    _pulse.dispose();
    _faintGlyph?.dispose();
    _solidGlyph?.dispose();
    super.dispose();
  }

  Offset _norm(Offset local, Size size) =>
      Offset(local.dx / size.width, local.dy / size.height);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final size = Size(c.maxWidth, c.maxHeight);
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onPanStart: (d) =>
              setState(() => widget.session.down(_norm(d.localPosition, size))),
          onPanUpdate: (d) {
            final done = widget.session.move(_norm(d.localPosition, size));
            setState(() {});
            if (done) widget.onStrokeDone();
          },
          onPanEnd: (_) => widget.session.up(),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(32),
              boxShadow: const [
                BoxShadow(blurRadius: 6, color: Color(0x22000000)),
              ],
            ),
            child: AnimatedBuilder(
              animation: _pulse,
              builder: (context, _) => CustomPaint(
                size: size,
                painter: _TracePainter(
                  session: widget.session,
                  pulse: _pulse.value,
                  glyph: _glyphInk == null ? null : _faintGlyph,
                  solidGlyph: _glyphInk == null ? null : _solidGlyph,
                  glyphInk: _glyphInk,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _TracePainter extends CustomPainter {
  _TracePainter({
    required this.session,
    required this.pulse,
    this.glyph,
    this.solidGlyph,
    this.glyphInk,
  });

  final TraceSession session;
  final double pulse;
  final TextPainter? glyph;
  final TextPainter? solidGlyph;
  final Rect? glyphInk;

  void _paintGlyph(Canvas canvas, Size size, TextPainter? tp) {
    final ink = glyphInk;
    if (tp == null || ink == null) return;
    final b = strokeBounds(session.item);
    final target = Rect.fromLTRB(
      b.left * size.width,
      b.top * size.height,
      b.right * size.width,
      b.bottom * size.height,
    );
    final fit = fitGlyphToStrokes(ink, target);
    canvas
      ..save()
      ..translate(fit.offset.dx, fit.offset.dy)
      ..scale(fit.scale);
    tp.paint(canvas, Offset.zero);
    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    Offset px(Offset p) => Offset(p.dx * size.width, p.dy * size.height);
    final width = size.width * 0.07;
    final item = session.item;

    // The real letter, faint, so the child sees what they are writing.
    _paintGlyph(canvas, size, glyph);

    // Every stroke as a soft guide.
    final guide = Paint()
      ..color = const Color(0x99EDE3CF)
      ..strokeWidth = width * 1.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    for (final s in item.strokes) {
      canvas.drawPath(_path(s, px), guide);
    }

    // Finished strokes, then the traced part of the current one.
    final done = Paint()
      ..color = YakoColors.sea
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    for (var i = 0; i < session.strokeIndex && i < item.strokes.length; i++) {
      canvas.drawPath(_path(item.strokes[i], px), done);
    }
    final traced = session.tracedPoints;
    if (traced.length > 1) canvas.drawPath(_path(traced, px), done);

    if (session.isDone) {
      // Finished: the letter shows in full.
      _paintGlyph(canvas, size, solidGlyph);
      return;
    }

    // Dots ahead on the current stroke.
    final dot = Paint()..color = const Color(0xFFC8A97A);
    final ahead = session.currentStroke.sublist(traced.length);
    for (var i = 0; i < ahead.length; i += 2) {
      canvas.drawCircle(px(ahead[i]), width * 0.18, dot);
    }
    // Arrow-like end marker.
    canvas.drawCircle(
      px(session.currentStroke.last),
      width * 0.35,
      Paint()..color = const Color(0xFF7A8B3C),
    );

    // The bead to drag.
    final bead = px(session.startPoint!);
    canvas.drawCircle(
      bead,
      width * (0.9 + pulse * 0.3),
      Paint()..color = const Color(0x55D9A441),
    );
    canvas.drawCircle(
      bead,
      width * 0.6,
      Paint()..color = const Color(0xFFD9A441),
    );
  }

  Path _path(List<Offset> pts, Offset Function(Offset) px) =>
      smoothPath(pts, map: px);

  @override
  bool shouldRepaint(_TracePainter old) => true;
}
