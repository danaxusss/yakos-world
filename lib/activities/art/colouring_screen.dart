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

/// The colouring book (ages 2–8): choose a picture, pick a colour from the
/// big swatches, tap a part of the picture to fill it. No wrong answers.
/// The pictures for the child's age come first.
class ColouringScreen extends StatefulWidget {
  const ColouringScreen({super.key});

  @override
  State<ColouringScreen> createState() => _ColouringScreenState();
}

class _ColouringScreenState extends State<ColouringScreen>
    with SingleTickerProviderStateMixin {
  ColorsPack? _colors;
  ColorItem? _color;
  List<ColouringPage> _pages = const [];

  /// One per page opened so far, so that going back keeps the colours.
  final Map<String, ColouringSession> _sessions = {};
  final Set<String> _celebrated = {};
  final ScrollController _chooserScroll = ScrollController();

  /// The page being coloured, or null while choosing a picture.
  int? _pageIndex;
  YakoPose _yako = YakoPose.painting;

  /// The latest fill spreads out from the finger.
  late final AnimationController _spread = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 350),
  );
  int? _spreadRegion;
  Offset _spreadFrom = Offset.zero;
  Color? _spreadUnder;

  ColouringSession _sessionOf(ColouringPage page) =>
      _sessions[page.id] ??= ColouringSession(page);
  AppServices get _services => AppServices.of(context);
  String get _lang => Localizations.localeOf(context).languageCode;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final (colors, book) = await (ColorsPack.load(), ColouringPack.load()).wait;
    if (!mounted) return;
    setState(() {
      _colors = colors;
      _color = colors.items.first;
      _pages = book.pagesFor(_services.settings.ageBand);
    });
    _sayInstruction();
  }

  @override
  void dispose() {
    _spread.dispose();
    _chooserScroll.dispose();
    super.dispose();
  }

  void _say(Utterance utterance) =>
      _services.voice.say(utterance, language: _lang);

  String _ui(String key) => 'assets/audio/$_lang/ui/$key.mp3';

  void _sayInstruction() {
    final l10n = AppLocalizations.of(context);
    _say(
      _pageIndex == null
          ? Utterance(l10n.colouringPick, clips: [_ui('colouringPick')])
          : Utterance(
              l10n.colouringInstruction,
              clips: [_ui('colouringInstruction')],
            ),
    );
  }

  void _pick(ColorItem item) {
    setState(() => _color = item);
    _say(Utterance(item.word(_lang), clips: [_colors!.wordClip(_lang, item)]));
  }

  void _tapPage(ColouringSession session, Offset point) {
    final color = _color;
    if (color == null) return;
    final before = session.page.regionAt(point);
    final under = before == null ? null : session.fillOf(before.id);
    final region = session.tap(point, color.color);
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
    });
    _spread.forward(from: 0);
    if (session.isComplete && _celebrated.add(session.page.id)) {
      final l10n = AppLocalizations.of(context);
      _say(Utterance(l10n.celebration, clips: [_ui('celebration')]));
      unawaited(celebrateFinish(context));
      setState(() => _yako = YakoPose.jumping);
    }
  }

  /// Opens the page at [index], or the chooser if it is null.
  void _open(int? index) {
    setState(() {
      _pageIndex = index;
      _spreadRegion = null;
      _yako = YakoPose.painting;
    });
    _sayInstruction();
  }

  @override
  Widget build(BuildContext context) {
    final colors = _colors;
    if (colors == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final index = _pageIndex;
    return Scaffold(
      backgroundColor: const Color(0xFFFBF3E6),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, c) => Row(
            children: [
              _buttons(short: c.maxHeight < 560),
              if (index == null)
                Expanded(child: _chooser())
              else ...[
                Expanded(child: _paper(_sessionOf(_pages[index]))),
                _swatches(colors),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// On a phone the buttons are smaller and Yako makes room for them.
  Widget _buttons({required bool short}) {
    final l10n = AppLocalizations.of(context);
    final index = _pageIndex;
    final size = short ? minTouchTarget : 88.0;
    final buttons = [
      BigRoundButton(
        icon: Icons.home_rounded,
        label: l10n.homeButton,
        color: YakoColors.olive,
        size: size,
        onPressed: () {
          _services.voice.stop();
          Navigator.of(context).pop();
        },
      ),
      BigRoundButton(
        icon: Icons.volume_up_rounded,
        label: l10n.repeatButton,
        color: YakoColors.terracotta,
        size: size,
        onPressed: _sayInstruction,
      ),
      if (index != null) ...[
        BigRoundButton(
          icon: Icons.grid_view_rounded,
          label: l10n.colouringPick,
          color: YakoColors.sea,
          size: size,
          onPressed: () => _open(null),
        ),
        BigRoundButton(
          icon: Icons.arrow_forward_rounded,
          label: l10n.colouringNext,
          color: YakoColors.sea,
          size: size,
          onPressed: () => _open((index + 1) % _pages.length),
        ),
      ],
    ];
    return Padding(
      padding: EdgeInsets.all(short ? 8 : 12),
      child: Column(
        children: [
          Expanded(
            child: Wrap(
              direction: Axis.vertical,
              spacing: short ? 8 : 12,
              runSpacing: 8,
              children: buttons,
            ),
          ),
          if (!short) YakoImage(_yako, height: 100),
        ],
      ),
    );
  }

  Widget _chooser() {
    final l10n = AppLocalizations.of(context);
    return GridView.builder(
      controller: _chooserScroll,
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 210,
        mainAxisSpacing: 16,
        crossAxisSpacing: 16,
      ),
      itemCount: _pages.length,
      itemBuilder: (context, i) => Semantics(
        button: true,
        label: l10n.colouringPictureNumber(i + 1),
        child: GestureDetector(
          onTap: () {
            _services.sounds.play(Sfx.tap);
            _open(i);
          },
          child: _Paper(
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: ColouringPainter(
                    _sessionOf(_pages[i]),
                    spread: const AlwaysStoppedAnimation(1),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _paper(ColouringSession session) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Center(
        child: AspectRatio(
          aspectRatio: 1,
          child: _PageView(
            key: ValueKey(session.page.id),
            session: session,
            label: AppLocalizations.of(context).colouringPicture,
            spread: _spread,
            spreadRegion: _spreadRegion,
            spreadFrom: _spreadFrom,
            spreadUnder: _spreadUnder,
            onTap: (point) => _tapPage(session, point),
          ),
        ),
      ),
    );
  }

  Widget _swatches(ColorsPack colors) {
    return SingleChildScrollView(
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
    );
  }
}

class _Paper extends StatelessWidget {
  const _Paper({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24),
      boxShadow: const [BoxShadow(blurRadius: 8, color: Color(0x33000000))],
    ),
    child: child,
  );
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
  final int? spreadRegion;
  final Offset spreadFrom;
  final Color? spreadUnder;
  final void Function(Offset pagePoint) onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      child: _Paper(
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

/// Paints a colouring page: each region's fill, then the ink.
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
  final int? spreadRegion;
  final Offset spreadFrom;
  final Color? spreadUnder;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = min(size.width, size.height) / ColouringPage.size;
    canvas.save();
    canvas.scale(scale);
    final page = session.page;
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
    }
    canvas.drawPath(page.ink, Paint()..color = YakoColors.ink);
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
