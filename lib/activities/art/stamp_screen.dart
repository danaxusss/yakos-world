import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../app/app_services.dart';
import '../../app/theme.dart';
import '../../audio/sounds.dart';
import '../../audio/voice.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../profiles/age_band.dart';
import '../../widgets/big_round_button.dart';
import '../../widgets/prop_picture.dart';
import '../../widgets/picture_art.dart';
import 'stamps.dart';

/// Stamp size for each age band: big stamps for little hands.
double stampSizeFor(AgeBand band) => switch (band) {
  AgeBand.littleExplorers => 110,
  AgeBand.curiousMinds => 96,
  AgeBand.youngLearners || AgeBand.brightStars => 80,
};

/// "Stamp a picture" on Art Corner (ages 2–8): pick a stamp, tap the
/// picture to stamp it. Stars, flowers, animals and Yako's family pop in.
/// Nothing is scored.
class StampScreen extends StatefulWidget {
  const StampScreen({super.key, this.pack, this.random});

  /// Injected in tests; loaded from assets otherwise.
  final StampPack? pack;
  final Random? random;

  @override
  State<StampScreen> createState() => _StampScreenState();
}

class _StampScreenState extends State<StampScreen> {
  StampPack? _pack;
  late final StampScene _scene = StampScene(random: widget.random);
  StampKind? _selected;

  /// Bumps on every change, so each new stamp pops in once.
  int _revision = 0;

  AppServices get _services => AppServices.of(context);
  String get _lang => Localizations.localeOf(context).languageCode;

  @override
  void initState() {
    super.initState();
    final pack = widget.pack;
    if (pack != null) {
      _pack = pack;
      _selected = pack.stamps.first;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _sayInstruction();
      });
    } else {
      StampPack.load().then((p) {
        if (!mounted) return;
        setState(() {
          _pack = p;
          _selected = p.stamps.first;
        });
        _sayInstruction();
      });
    }
  }

  void _sayInstruction() {
    final l10n = AppLocalizations.of(context);
    _services.voice.say(
      Utterance(
        l10n.gamesBStampInstruction,
        clips: ['assets/audio/$_lang/ui/gamesBStampInstruction.mp3'],
      ),
      language: _lang,
    );
  }

  void _pick(StampKind kind) {
    _services.sounds.play(Sfx.tap);
    setState(() => _selected = kind);
  }

  void _stampAt(Offset local, Size paper) {
    final kind = _selected;
    if (kind == null || paper.isEmpty) return;
    _services.sounds.play(kind.friend ? Sfx.giggle : Sfx.tap);
    setState(() {
      _scene.stamp(
        kind,
        Point(local.dx / paper.width, local.dy / paper.height),
        size: stampSizeFor(_services.settings.ageBand),
      );
      _revision++;
    });
  }

  void _changed(VoidCallback change) {
    _services.sounds.play(Sfx.whoosh);
    setState(() {
      change();
      _revision++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final pack = _pack;
    if (pack == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      body: SafeArea(
        child: Row(
          // Tools start at the top, so Home sits in the top corner as on
          // every other screen.
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SingleChildScrollView(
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
                    onPressed: () => _changed(_scene.undo),
                  ),
                  const SizedBox(height: 16),
                  BigRoundButton(
                    icon: Icons.delete_sweep_rounded,
                    picture: propPath('sponge'),
                    label: l10n.drawingClear,
                    color: YakoColors.terracotta,
                    onPressed: () => _changed(_scene.clear),
                  ),
                  const SizedBox(height: 16),
                  BigRoundButton(
                    icon: Icons.wallpaper_rounded,
                    label: l10n.gamesBStampBackground,
                    color: const Color(0xFFE08A2E),
                    onPressed: () => _changed(_scene.nextBackground),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: _Paper(
                  scene: _scene,
                  revision: _revision,
                  label: l10n.drawingPaper,
                  onTap: _stampAt,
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
                    for (final kind in pack.stamps)
                      _StampChip(
                        kind: kind,
                        label: kind.word(_lang),
                        selected: _selected == kind,
                        onTap: () => _pick(kind),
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

/// Draws a stamp: its picture, or its emoji placeholder.
class StampView extends StatelessWidget {
  const StampView(this.kind, {super.key, required this.size});

  final StampKind kind;
  final double size;

  @override
  Widget build(BuildContext context) {
    final picture = kind.picture;
    if (picture != null) {
      return PictureArt(picture, size: size, fallback: Icons.star_rounded);
    }
    return SizedBox.square(
      dimension: size,
      child: FittedBox(
        child: Text(kind.emoji!, style: TextStyle(fontSize: size * 0.8)),
      ),
    );
  }
}

/// The picture: a background and the stamps on it. Each tap stamps.
class _Paper extends StatelessWidget {
  const _Paper({
    required this.scene,
    required this.revision,
    required this.label,
    required this.onTap,
  });

  final StampScene scene;
  final int revision;
  final String label;
  final void Function(Offset local, Size paper) onTap;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final stamps = scene.stamps;
    return Semantics(
      label: label,
      button: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: LayoutBuilder(
          builder: (context, c) {
            final size = c.biggest;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: (d) => onTap(d.localPosition, size),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Image.asset(
                      stampBackgroundPicture(scene.background),
                      fit: BoxFit.cover,
                      excludeFromSemantics: true,
                      gaplessPlayback: true,
                      frameBuilder: (context, child, frame, sync) =>
                          frame == null && !sync
                          ? CustomPaint(
                              painter: StampBackgroundPainter(scene.background),
                            )
                          : child,
                      errorBuilder: (context, error, stack) => CustomPaint(
                        painter: StampBackgroundPainter(scene.background),
                      ),
                    ),
                  ),
                  for (var i = 0; i < stamps.length; i++)
                    Positioned(
                      key: ObjectKey(stamps[i]),
                      left: stamps[i].at.x * size.width - stamps[i].size / 2,
                      top: stamps[i].at.y * size.height - stamps[i].size / 2,
                      width: stamps[i].size,
                      height: stamps[i].size,
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: reduceMotion ? 1 : 0, end: 1),
                        duration: const Duration(milliseconds: 500),
                        curve: Curves.elasticOut,
                        builder: (context, t, child) => Transform.rotate(
                          angle: stamps[i].angle * t,
                          child: Transform.scale(scale: t, child: child),
                        ),
                        child: ExcludeSemantics(
                          child: StampView(
                            stamps[i].kind,
                            size: stamps[i].size,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// The illustrated background (`assets/pictures/scenes/`).
String stampBackgroundPicture(StampBackground background) =>
    'assets/pictures/scenes/${switch (background) {
      StampBackground.meadow => 'meadow',
      StampBackground.sea => 'sea',
      StampBackground.night => 'night_sky',
    }}.jpg';

/// Simple painted backgrounds: a meadow, the sea, a night sky. Shown until
/// the picture is decoded, or if it is missing.
class StampBackgroundPainter extends CustomPainter {
  const StampBackgroundPainter(this.background);

  final StampBackground background;

  @override
  void paint(Canvas canvas, Size size) {
    final (sky, ground, groundTop) = switch (background) {
      StampBackground.meadow => (
        const Color(0xFFCDEBFA),
        const Color(0xFF8CCB6E),
        0.65,
      ),
      StampBackground.sea => (
        const Color(0xFFDDF1FB),
        const Color(0xFF4FA3D1),
        0.5,
      ),
      StampBackground.night => (
        const Color(0xFF2C3566),
        const Color(0xFF3D5A45),
        0.75,
      ),
    };
    canvas.drawRect(Offset.zero & size, Paint()..color = sky);
    final top = size.height * groundTop;
    final path = Path()..moveTo(0, top);
    // Gentle hills or waves.
    const bumps = 4;
    for (var i = 0; i < bumps; i++) {
      final x0 = size.width * i / bumps;
      final x1 = size.width * (i + 1) / bumps;
      path.quadraticBezierTo((x0 + x1) / 2, top - size.height * 0.05, x1, top);
    }
    path
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = ground);
    if (background == StampBackground.night) {
      canvas.drawCircle(
        Offset(size.width * 0.82, size.height * 0.18),
        size.shortestSide * 0.08,
        Paint()..color = const Color(0xFFFFF1B8),
      );
    }
  }

  @override
  bool shouldRepaint(StampBackgroundPainter old) =>
      old.background != background;
}

class _StampChip extends StatelessWidget {
  const _StampChip({
    required this.kind,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final StampKind kind;
  final String label;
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
          scale: selected ? 1.15 : 1,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutBack,
          child: Container(
            width: minTouchTarget,
            height: minTouchTarget,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(
                color: selected ? YakoColors.ink : Colors.white,
                width: selected ? 5 : 3,
              ),
              boxShadow: const [
                BoxShadow(blurRadius: 4, color: Color(0x33000000)),
              ],
            ),
            child: ExcludeSemantics(child: StampView(kind, size: 48)),
          ),
        ),
      ),
    );
  }
}
