import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../app/app_services.dart';
import '../../app/theme.dart';
import '../../audio/voice.dart';
import '../../content/colors_pack.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../widgets/big_round_button.dart';
import '../../widgets/picture_art.dart';
import '../../widgets/prop_picture.dart';
import 'drawing.dart';

/// Brush widths in logical pixels.
const double thinBrush = 10;
const double thickBrush = 28;

/// Free drawing (ages 2–8): pick a colour, draw with a finger. Every colour
/// says its name. Nothing is scored.
class DrawingScreen extends StatefulWidget {
  const DrawingScreen({super.key});

  @override
  State<DrawingScreen> createState() => _DrawingScreenState();
}

class _DrawingScreenState extends State<DrawingScreen> {
  ColorsPack? _colors;
  final Drawing _drawing = Drawing();
  int _revision = 0;
  ColorItem? _color;
  double _width = thickBrush;
  bool _eraser = false;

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

  void _say(Utterance utterance) =>
      _services.voice.say(utterance, language: _lang);

  String _ui(String key) => 'assets/audio/$_lang/ui/$key.mp3';

  void _sayInstruction() {
    final l10n = AppLocalizations.of(context);
    _say(
      Utterance(l10n.drawingInstruction, clips: [_ui('drawingInstruction')]),
    );
  }

  void _pick(ColorItem item) {
    setState(() {
      _color = item;
      _eraser = false;
    });
    _say(Utterance(item.word(_lang), clips: [_colors!.wordClip(_lang, item)]));
  }

  void _changed(VoidCallback change) => setState(() {
    change();
    _revision++;
  });

  /// Width of the palette for [chips] tools in a column [height] high: two
  /// columns when they fit, more on a short screen so black and the eraser
  /// stay in view.
  static double _paletteWidth(int chips, double height) {
    const gap = 12.0;
    final rows = max(1, ((height - 24 + gap) / (minTouchTarget + gap)).floor());
    final columns = max(2, (chips / rows).ceil());
    return columns * minTouchTarget + (columns - 1) * gap + 1;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = _colors;
    if (colors == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      body: SafeArea(
        child: Row(
          children: [
            // Tools: home, undo, clear.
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
                    icon: Icons.undo_rounded,
                    label: l10n.drawingUndo,
                    color: YakoColors.sea,
                    onPressed: () => _changed(_drawing.undo),
                  ),
                  const SizedBox(height: 16),
                  BigRoundButton(
                    icon: Icons.delete_sweep_rounded,
                    picture: propPath('sponge'),
                    label: l10n.drawingClear,
                    color: YakoColors.terracotta,
                    onPressed: () => _changed(_drawing.clear),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: _Paper(
                  drawing: _drawing,
                  revision: _revision,
                  label: l10n.drawingPaper,
                  onStart: (p) => _changed(
                    () => _drawing.start(
                      p,
                      color: _color!.color,
                      width: _eraser ? thickBrush * 1.5 : _width,
                      eraser: _eraser,
                    ),
                  ),
                  onMove: (p) => _changed(() => _drawing.extend(p)),
                  onEnd: () => _drawing.end(),
                ),
              ),
            ),
            // Palette and brushes.
            LayoutBuilder(
              builder: (context, box) => SingleChildScrollView(
                padding: const EdgeInsets.all(12),
                child: SizedBox(
                  width: _paletteWidth(colors.items.length + 3, box.maxHeight),
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      _ToolChip(
                        label: l10n.drawingThin,
                        selected: !_eraser && _width == thinBrush,
                        onTap: () => setState(() {
                          _width = thinBrush;
                          _eraser = false;
                        }),
                        child: _Dot(size: thinBrush, color: _color!.color),
                      ),
                      _ToolChip(
                        label: l10n.drawingThick,
                        selected: !_eraser && _width == thickBrush,
                        onTap: () => setState(() {
                          _width = thickBrush;
                          _eraser = false;
                        }),
                        child: _Dot(size: thickBrush, color: _color!.color),
                      ),
                      for (final item in colors.items)
                        _ToolChip(
                          label: item.word(_lang),
                          selected: !_eraser && _color == item,
                          color: item.color,
                          onTap: () => _pick(item),
                        ),
                      _ToolChip(
                        label: l10n.drawingEraser,
                        selected: _eraser,
                        onTap: () => setState(() => _eraser = true),
                        child: PictureArt(
                          propPath('eraser'),
                          size: 50,
                          fallback: Icons.auto_fix_normal_rounded,
                          fallbackColor: YakoColors.ink,
                        ),
                      ),
                    ],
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

/// White paper that follows one finger.
class _Paper extends StatelessWidget {
  const _Paper({
    required this.drawing,
    required this.revision,
    required this.label,
    required this.onStart,
    required this.onMove,
    required this.onEnd,
  });

  final Drawing drawing;
  final int revision;
  final String label;
  final void Function(Offset point) onStart;
  final void Function(Offset point) onMove;
  final VoidCallback onEnd;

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
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onPanStart: (d) => onStart(d.localPosition),
            onPanUpdate: (d) => onMove(d.localPosition),
            onPanEnd: (_) => onEnd(),
            onPanCancel: onEnd,
            child: CustomPaint(
              painter: DrawingPainter(drawing, revision: revision),
              child: const SizedBox.expand(),
            ),
          ),
        ),
      ),
    );
  }
}

class _ToolChip extends StatelessWidget {
  const _ToolChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.color = Colors.white,
    this.child,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color color;
  final Widget? child;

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
            alignment: Alignment.center,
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
            child: child,
          ),
        ),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}
