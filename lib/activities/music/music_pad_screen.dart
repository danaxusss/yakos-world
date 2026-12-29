import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../app/app_services.dart';
import '../../app/theme.dart';
import '../../audio/tone_player.dart';
import '../../audio/voice.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../widgets/big_round_button.dart';
import '../../widgets/yako_image.dart';
import 'sound_pad_pack.dart';

/// Icons for the round pads if their pictures are missing.
const Map<String, IconData> padIcons = {
  'drum': Icons.album_rounded,
  'bell': Icons.notifications_rounded,
  'shaker': Icons.grain_rounded,
};

/// Illustrated instruments, used on the pads that have one.
const Map<String, String> padPictures = {
  'drum': 'assets/pictures/props/drum_big.png',
  'bell': 'assets/pictures/props/bell.png',
  // Qraqeb: Moroccan iron castanets.
  'shaker': 'assets/pictures/props/qraqeb.png',
};

/// Music pad (ages 2–8): free play on a xylophone, a drum, a bell and a
/// shaker. Cause and effect: every tap makes a sound and a bounce. No rules,
/// no score, no wrong taps.
class MusicPadScreen extends StatefulWidget {
  const MusicPadScreen({super.key, this.tones});

  /// Plays the notes; a device player is made when null.
  final TonePlayer? tones;

  @override
  State<MusicPadScreen> createState() => _MusicPadScreenState();
}

class _MusicPadScreenState extends State<MusicPadScreen> {
  SoundPadPack? _pack;
  late final TonePlayer _tones = widget.tones ?? createTonePlayer();
  YakoPose _yako = YakoPose.happy;
  int _taps = 0;

  AppServices get _services => AppServices.of(context);
  String get _lang => Localizations.localeOf(context).languageCode;

  @override
  void initState() {
    super.initState();
    SoundPadPack.load().then((pack) {
      if (!mounted) return;
      setState(() => _pack = pack);
      _sayInstruction();
    });
  }

  @override
  void dispose() {
    if (widget.tones == null) _tones.dispose();
    super.dispose();
  }

  void _sayInstruction() {
    final l10n = AppLocalizations.of(context);
    _services.voice.say(
      Utterance(
        l10n.musicPadInstruction,
        clips: ['assets/audio/$_lang/ui/musicPadInstruction.mp3'],
      ),
      language: _lang,
    );
  }

  void _play(SoundPadItem item) {
    _tones.play(item.timbre, item.note);
    setState(() {
      _taps++;
      // Yako dances along.
      _yako = const [
        YakoPose.happy,
        YakoPose.jumping,
        YakoPose.laughing,
        YakoPose.clapping,
      ][_taps % 4];
    });
  }

  String _padLabel(AppLocalizations l10n, SoundPadItem pad) => switch (pad.id) {
    'drum' => l10n.musicDrum,
    'bell' => l10n.musicBell,
    'shaker' => l10n.musicShaker,
    _ => pad.id,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final pack = _pack;
    return Scaffold(
      body: SafeArea(
        child: pack == null
            ? const Center(child: CircularProgressIndicator())
            : LayoutBuilder(
                builder: (context, screen) => Column(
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
                            // Smaller on a phone held sideways, so the pads
                            // keep their size.
                            child: Center(
                              child: YakoImage(
                                _yako,
                                // Only the instruments sound here.
                                poseSounds: false,
                                height: screen.maxHeight < 500 ? 88 : 130,
                              ),
                            ),
                          ),
                          BigRoundButton(
                            icon: Icons.volume_up_rounded,
                            label: l10n.repeatButton,
                            color: YakoColors.terracotta,
                            onPressed: _sayInstruction,
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      flex: 3,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Xylophone(
                          bars: pack.bars,
                          onTap: _play,
                          labelOf: (i) => l10n.musicBarLabel(i + 1),
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: LayoutBuilder(
                        builder: (context, c) {
                          final count = max(1, pack.pads.length);
                          // As big as fits, never under the 88 px floor.
                          final size = max(
                            88.0,
                            min(
                              min(c.maxHeight - 16, 150.0),
                              (c.maxWidth - 24.0 * (count + 1)) / count,
                            ),
                          );
                          return Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              for (final pad in pack.pads)
                                SoundPadButton(
                                  key: ValueKey('pad-${pad.id}'),
                                  label: _padLabel(l10n, pad),
                                  color: pad.color,
                                  size: size,
                                  picture: padPictures[pad.id],
                                  icon:
                                      padIcons[pad.id] ??
                                      Icons.music_note_rounded,
                                  onTap: () => _play(pad),
                                ),
                            ],
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

/// Coloured bars, low notes long on the left, high notes short on the right,
/// like a real xylophone. The instrument keeps this order in Arabic too.
class Xylophone extends StatelessWidget {
  const Xylophone({
    super.key,
    required this.bars,
    required this.onTap,
    required this.labelOf,
    this.lit = const {},
  });

  final List<SoundPadItem> bars;
  final void Function(SoundPadItem bar) onTap;
  final String Function(int index) labelOf;

  /// Bars that glow, for example while Yako plays a tune.
  final Set<String> lit;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final gap = 8.0;
          final width = max(
            minTouchTarget,
            (constraints.maxWidth - gap * (bars.length - 1)) / bars.length,
          );
          return Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < bars.length; i++)
                Padding(
                  padding: EdgeInsets.only(left: i == 0 ? 0 : gap),
                  child: SizedBox(
                    width: width,
                    height:
                        constraints.maxHeight *
                        (1 - 0.35 * i / max(1, bars.length - 1)),
                    child: SoundPadButton(
                      label: labelOf(i),
                      color: bars[i].color,
                      round: false,
                      glow: lit.contains(bars[i].id),
                      onTap: () => onTap(bars[i]),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// A big pad that bounces the moment a finger touches it.
class SoundPadButton extends StatefulWidget {
  const SoundPadButton({
    super.key,
    required this.label,
    required this.color,
    required this.onTap,
    this.icon,
    this.picture,
    this.round = true,
    this.glow = false,
    this.size = 120,
  });

  final String label;
  final Color color;
  final VoidCallback onTap;
  final IconData? icon;

  /// An illustrated instrument, shown instead of [icon] on a light pad.
  final String? picture;
  final bool round;
  final bool glow;

  /// Diameter of a round pad.
  final double size;

  @override
  State<SoundPadButton> createState() => _SoundPadButtonState();
}

class _SoundPadButtonState extends State<SoundPadButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bounce = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
  );

  @override
  void dispose() {
    _bounce.dispose();
    super.dispose();
  }

  void _down() {
    _bounce.forward(from: 0);
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    final shape = widget.round
        ? const CircleBorder()
        : RoundedRectangleBorder(borderRadius: BorderRadius.circular(20));
    final picture = widget.picture;
    final base = picture == null
        ? widget.color
        : Color.lerp(widget.color, Colors.white, 0.7)!;
    Widget pad = AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      decoration: ShapeDecoration(
        color: widget.glow ? Color.lerp(base, Colors.white, 0.45) : base,
        shape: shape,
        shadows: [
          BoxShadow(
            blurRadius: widget.glow ? 18 : 6,
            spreadRadius: widget.glow ? 4 : 0,
            color: widget.glow ? widget.color : const Color(0x33000000),
          ),
        ],
      ),
      child: picture != null
          ? Padding(
              padding: EdgeInsets.all(widget.size * 0.14),
              child: Image.asset(
                picture,
                fit: BoxFit.contain,
                excludeFromSemantics: true,
                errorBuilder: (context, error, stack) => Icon(
                  widget.icon ?? Icons.music_note_rounded,
                  size: widget.size * 0.5,
                  color: widget.color,
                ),
              ),
            )
          : widget.icon == null
          ? null
          : Icon(widget.icon, size: widget.size * 0.5, color: Colors.white),
    );
    if (widget.round) {
      pad = SizedBox.square(dimension: widget.size, child: pad);
    }
    return Semantics(
      button: true,
      label: widget.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _down(),
        child: AnimatedBuilder(
          animation: _bounce,
          builder: (context, child) => Transform.scale(
            // Quick squash and spring back.
            scale: 1 - 0.12 * sin(pi * _bounce.value),
            child: child,
          ),
          child: pad,
        ),
      ),
    );
  }
}
