import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../app/app_services.dart';
import '../../app/theme.dart';
import '../../audio/sounds.dart';
import '../../audio/voice.dart';
import '../../content/colors_pack.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../rewards/celebration.dart';
import '../../widgets/big_round_button.dart';
import '../../widgets/yako_image.dart';
import 'colouring.dart';

/// Colouring pages (ages 2–8): pick a colour from the big swatches, tap a
/// part of the picture to fill it. No wrong answers; a page is finished when
/// every part has a colour.
class ColouringScreen extends StatefulWidget {
  const ColouringScreen({super.key, this.pages});

  /// Defaults to [colouringPages].
  final List<ColouringPage>? pages;

  @override
  State<ColouringScreen> createState() => _ColouringScreenState();
}

class _ColouringScreenState extends State<ColouringScreen>
    with SingleTickerProviderStateMixin {
  ColorsPack? _colors;
  ColorItem? _color;
  int _pageIndex = 0;
  late ColouringSession _session = ColouringSession(_pages.first);
  YakoPose _yako = YakoPose.drawing;
  bool _done = false;

  /// The latest fill spreads out from the finger.
  late final AnimationController _spread = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 350),
  );
  String? _spreadRegion;
  Offset _spreadFrom = Offset.zero;
  Color? _spreadUnder;

  List<ColouringPage> get _pages => widget.pages ?? colouringPages;
  AppServices get _services => AppServices.of(context);
  String get _lang => Localizations.localeOf(context).languageCode;

  @override
  void initState() {
    super.initState();
    ColorsPack.load().then((pack) {
      if (!mounted) return;
      setState(() {
        _colors = pack;
        _color = pack.items.first;
      });
      _sayInstruction();
    });
  }

  @override
  void dispose() {
    _spread.dispose();
    super.dispose();
  }

  void _say(Utterance utterance) =>
      _services.voice.say(utterance, language: _lang);

  String _ui(String key) => 'assets/audio/$_lang/ui/$key.mp3';

  void _sayInstruction() {
    final l10n = AppLocalizations.of(context);
    _say(
      Utterance(
        l10n.colouringInstruction,
        clips: [_ui('colouringInstruction')],
      ),
    );
  }

  void _pick(ColorItem item) {
    setState(() => _color = item);
    _say(Utterance(item.word(_lang), clips: [_colors!.wordClip(_lang, item)]));
  }

  void _tapPage(Offset point) {
    final color = _color;
    if (color == null) return;
    final before = _session.page.regionAt(point);
    final under = before == null ? null : _session.fillOf(before.id);
    final region = _session.tap(point, color.color);
    if (region == null) {
      // The paper: say the colour, so the tap is not silent.
      _say(
        Utterance(color.word(_lang), clips: [_colors!.wordClip(_lang, color)]),
      );
      return;
    }
    _services.sounds.play(Sfx.tap);
    setState(() {
      _spreadRegion = region.id;
      _spreadFrom = point;
      _spreadUnder = under;
      _yako = YakoPose.happy;
    });
    _spread.forward(from: 0);
    if (_session.isComplete && !_done) {
      final l10n = AppLocalizations.of(context);
      _done = true;
      _say(Utterance(l10n.celebration, clips: [_ui('celebration')]));
      unawaited(celebrateFinish(context));
      setState(() => _yako = YakoPose.jumping);
    }
  }

  void _nextPage() {
    setState(() {
      _pageIndex = (_pageIndex + 1) % _pages.length;
      _session = ColouringSession(_pages[_pageIndex]);
      _spreadRegion = null;
      _done = false;
      _yako = YakoPose.drawing;
    });
    _sayInstruction();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = _colors;
    if (colors == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      backgroundColor: const Color(0xFFFBF3E6),
      body: SafeArea(
        child: Row(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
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
                  const SizedBox(height: 16),
                  BigRoundButton(
                    icon: Icons.volume_up_rounded,
                    label: l10n.repeatButton,
                    color: YakoColors.terracotta,
                    onPressed: _sayInstruction,
                  ),
                  const SizedBox(height: 16),
                  BigRoundButton(
                    icon: Icons.arrow_forward_rounded,
                    label: l10n.colouringNext,
                    color: YakoColors.sea,
                    onPressed: _nextPage,
                  ),
                  const Spacer(),
                  YakoImage(_yako, height: 100),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Center(
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: _PageView(
                      key: ValueKey(_session.page.id),
                      session: _session,
                      label: l10n.colouringPicture,
                      spread: _spread,
                      spreadRegion: _spreadRegion,
                      spreadFrom: _spreadFrom,
                      spreadUnder: _spreadUnder,
                      onTap: _tapPage,
                    ),
                  ),
                ),
              ),
            ),
            SingleChildScrollView(
              padding: const EdgeInsets.all(12),
              child: SizedBox(
                width: 2 * minTouchTarget + 24,
                child: Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (final item in colors.items)
                      _Swatch(
                        label: item.word(_lang),
                        color: item.color,
                        selected: _color == item,
                        onTap: () => _pick(item),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The page on white paper. Taps are turned into page units.
class _PageView extends StatelessWidget {
  const _PageView({
    super.key,
    required this.session,
    required this.label,
    required this.spread,
    required this.spreadRegion,
    required this.spreadFrom,
    required this.spreadUnder,
    required this.onTap,
  });

  final ColouringSession session;
  final String label;
  final Animation<double> spread;
  final String? spreadRegion;
  final Offset spreadFrom;
  final Color? spreadUnder;
  final void Function(Offset pagePoint) onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: const [BoxShadow(blurRadius: 8, color: Color(0x33000000))],
        ),
        child: LayoutBuilder(
          builder: (context, c) {
            final scale = min(c.maxWidth, c.maxHeight) / ColouringPage.size;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: (d) => onTap(d.localPosition / scale),
              child: CustomPaint(
                painter: ColouringPainter(
                  session,
                  spread: spread,
                  spreadRegion: spreadRegion,
                  spreadFrom: spreadFrom,
                  spreadUnder: spreadUnder,
                ),
                child: const SizedBox.expand(),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Paints a colouring page: each region's fill, then its outline.
class ColouringPainter extends CustomPainter {
  ColouringPainter(
    this.session, {
    required this.spread,
    this.spreadRegion,
    this.spreadFrom = Offset.zero,
    this.spreadUnder,
  }) : super(repaint: spread);

  final ColouringSession session;
  final Animation<double> spread;
  final String? spreadRegion;
  final Offset spreadFrom;
  final Color? spreadUnder;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = min(size.width, size.height) / ColouringPage.size;
    canvas.save();
    canvas.scale(scale);
    final page = session.page;
    final line = Paint()
      ..color = YakoColors.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    // Each region is outlined right after its own fill, in z-order, so a
    // region on top hides the lines of the regions under it.
    for (final region in page.regions) {
      final fill = session.fillOf(region.id) ?? Colors.white;
      if (region.id == spreadRegion && spread.value < 1) {
        canvas.drawPath(
          region.path,
          Paint()..color = spreadUnder ?? Colors.white,
        );
        canvas.save();
        canvas.clipPath(region.path);
        canvas.drawCircle(
          spreadFrom,
          spread.value * ColouringPage.size * 1.5,
          Paint()..color = fill,
        );
        canvas.restore();
      } else {
        canvas.drawPath(region.path, Paint()..color = fill);
      }
      canvas.drawPath(region.path, line);
    }
    final details = page.details;
    if (details != null) canvas.drawPath(details, line);
    canvas.restore();
  }

  @override
  bool shouldRepaint(ColouringPainter old) => true;
}

class _Swatch extends StatelessWidget {
  const _Swatch({
    required this.label,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedScale(
          scale: selected ? 1.12 : 1,
          duration: const Duration(milliseconds: 150),
          child: Container(
            width: minTouchTarget,
            height: minTouchTarget,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(
                color: selected ? YakoColors.ink : Colors.white,
                width: selected ? 5 : 3,
              ),
              boxShadow: const [
                BoxShadow(blurRadius: 4, color: Color(0x33000000)),
              ],
            ),
            child: selected
                ? const Icon(Icons.brush_rounded, color: Colors.white, size: 32)
                : null,
          ),
        ),
      ),
    );
  }
}
