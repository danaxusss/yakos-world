import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:video_player/video_player.dart';

import '../app/app_services.dart';
import '../l10n/generated/app_localizations.dart';
import '../parent/sleep_screen.dart';
import 'logo_intro.dart';

/// Plays the film opening once: the logo coming together with its music.
/// Calls [onDone] once, at the end or when a tap skips it.
///
/// With "less motion", or on a device that can't start the video quickly,
/// [LogoIntro] is shown instead.
class VideoIntro extends StatefulWidget {
  const VideoIntro({super.key, required this.onDone});

  static const String asset = 'assets/intro/intro.mp4';

  /// A video that hasn't started by then is replaced by [LogoIntro].
  static const Duration openTime = Duration(seconds: 3);

  /// A video that gets stuck may take this much longer than it should.
  static const Duration patience = Duration(seconds: 5);

  final VoidCallback onDone;

  @override
  State<VideoIntro> createState() => _VideoIntroState();
}

class _VideoIntroState extends State<VideoIntro> {
  /// The video's own sky, around it and before it starts.
  static const Color _sky = Color(0xFF6CC5EE);

  /// The logo is inside this middle part of the picture's width; the clouds
  /// beside it may be cut off on narrow screens.
  static const double _logoWidth = 0.6;

  VideoPlayerController? _player;
  Timer? _stuck;
  bool _started = false;

  /// The first picture is on screen. Until then the sky hides the black
  /// behind the video.
  bool _moving = false;
  bool _logo = false;
  bool _asleep = false;
  bool _done = false;

  bool get _ready => _player?.value.isInitialized ?? false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final wasAsleep = _asleep;
    _asleep = PlayTimeScope.sleepingOf(context);
    if (_started) {
      if (_asleep != wasAsleep && _ready && !_logo) {
        unawaited(_asleep ? _player!.pause() : _player!.play());
      }
      return;
    }
    _started = true;
    _logo = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final sound = AppServices.maybeOf(context)?.settings.parent.sound ?? true;
    if (!_logo) unawaited(_open(sound ? 1 : 0));
  }

  Future<void> _open(double volume) async {
    try {
      final player = _player = VideoPlayerController.asset(VideoIntro.asset);
      await _start(player, volume).timeout(VideoIntro.openTime);
      if (!mounted) return;
      player.addListener(_onPlayer);
      // Never leave a child on a frozen picture when the app opens.
      _stuck = Timer(player.value.duration + VideoIntro.patience, _finish);
      setState(() {});
    } catch (e) {
      debugPrint('No opening video: $e');
      _showLogo();
    }
  }

  Future<void> _start(VideoPlayerController player, double volume) async {
    await player.initialize();
    if (!mounted || _logo) return;
    await player.setVolume(volume);
    if (mounted && !_logo && !_asleep) await player.play();
  }

  void _onPlayer() {
    final value = _player!.value;
    if (value.hasError) {
      _showLogo();
    } else if (value.isCompleted) {
      _finish();
    } else if (!_moving && value.position > Duration.zero) {
      setState(() => _moving = true);
    }
  }

  void _showLogo() {
    if (!mounted || _logo || _done) return;
    _closePlayer();
    setState(() => _logo = true);
  }

  void _closePlayer() {
    _stuck?.cancel();
    final player = _player;
    _player = null;
    player?.removeListener(_onPlayer);
    unawaited(player?.dispose());
  }

  void _finish() {
    if (_done || !mounted) return;
    _done = true;
    // Quiet at once: the next screen may fade in over this one.
    if (_ready) unawaited(_player!.pause());
    widget.onDone();
  }

  @override
  void dispose() {
    _closePlayer();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_logo) return LogoIntro(onDone: _finish);
    return Semantics(
      label: AppLocalizations.of(context).appTitle,
      image: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: _finish,
        child: ColoredBox(
          color: _sky,
          child: _ready ? _video(_player!) : const SizedBox.expand(),
        ),
      ),
    );
  }

  Widget _video(VideoPlayerController player) => LayoutBuilder(
    builder: (context, box) {
      final ratio = player.value.aspectRatio;
      final widest = box.maxWidth / _logoWidth;
      final height = widest / ratio < box.maxHeight
          ? widest / ratio
          : box.maxHeight;
      return ClipRect(
        child: OverflowBox(
          maxWidth: double.infinity,
          child: SizedBox(
            width: height * ratio,
            height: height,
            // The desktop player's picture is see-through: on anything but
            // black it would look washed out.
            child: ColoredBox(
              color: const Color(0xFF000000),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  VideoPlayer(player),
                  AnimatedOpacity(
                    opacity: _moving ? 0 : 1,
                    duration: const Duration(milliseconds: 150),
                    child: const ColoredBox(color: _sky),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}
