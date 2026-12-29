import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:video_player/video_player.dart';

import '../intro/logo_intro.dart';
import '../parent/sleep_screen.dart';

/// The film opening shown before a video a parent added: the logo coming
/// together with its music. A tap skips it. The included videos have it in
/// the recording already.
///
/// With "less motion" the still logo is shown instead, and a device that
/// can't play the opening goes straight to the video.
class TvIntro extends StatefulWidget {
  const TvIntro({super.key, required this.onDone, this.volume = 1});

  static const String asset = 'assets/videos/intro.mp4';

  final VoidCallback onDone;
  final double volume;

  @override
  State<TvIntro> createState() => _TvIntroState();
}

class _TvIntroState extends State<TvIntro> {
  static const Duration _openTime = Duration(seconds: 5);

  /// The opening's own sky, so there is no flash of black before it.
  static const Color _sky = Color(0xFF6CC5EE);

  VideoPlayerController? _player;
  bool _started = false;
  bool _still = false;
  bool _asleep = false;
  bool _done = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final wasAsleep = _asleep;
    _asleep = PlayTimeScope.sleepingOf(context);
    if (_started) {
      if (_asleep != wasAsleep && _ready) {
        unawaited(_asleep ? _player!.pause() : _player!.play());
      }
      return;
    }
    _started = true;
    _still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (!_still) unawaited(_open());
  }

  bool get _ready => _player?.value.isInitialized ?? false;

  Future<void> _open() async {
    final player = _player = VideoPlayerController.asset(TvIntro.asset);
    try {
      await player.initialize().timeout(_openTime);
      if (!mounted) return;
      await player.setVolume(widget.volume);
      if (!mounted) return;
      player.addListener(_onPlayer);
      setState(() {});
      if (!_asleep) await player.play();
    } catch (e) {
      debugPrint('Opening skipped: $e');
      _finish();
    }
  }

  void _onPlayer() {
    final value = _player!.value;
    if (value.hasError || value.isCompleted) _finish();
  }

  void _finish() {
    if (_done || !mounted) return;
    _done = true;
    widget.onDone();
  }

  @override
  void dispose() {
    _player?.removeListener(_onPlayer);
    unawaited(_player?.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_still) return LogoIntro(onDone: _finish);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTap: _finish,
      child: ColoredBox(
        color: _sky,
        child: !_ready
            ? const SizedBox.expand()
            : Center(
                child: AspectRatio(
                  aspectRatio: _player!.value.aspectRatio,
                  child: VideoPlayer(_player!),
                ),
              ),
      ),
    );
  }
}
