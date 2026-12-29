import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../app/app_services.dart';
import '../app/theme.dart';
import '../l10n/generated/app_localizations.dart';
import '../parent/sleep_screen.dart';
import '../widgets/big_round_button.dart';
import '../widgets/yako_image.dart';
import 'tv_intro.dart';
import 'tv_library.dart';
import 'tv_strings.dart';
import 'tv_time.dart';

/// Plays one video, filling the screen. A tap shows the big play/pause
/// button. When the video ends the child is back at the shelf: nothing
/// starts by itself.
class TvPlayerScreen extends StatefulWidget {
  const TvPlayerScreen({super.key, required this.video, required this.time});

  final TvVideo video;
  final TvTime time;

  @override
  State<TvPlayerScreen> createState() => _TvPlayerScreenState();
}

class _TvPlayerScreenState extends State<TvPlayerScreen> {
  static const Duration _tick = Duration(seconds: 1);
  static const Duration _controlsStay = Duration(seconds: 3);

  /// A file that isn't ready by then is not a video this device can play.
  static const Duration _openTime = Duration(seconds: 15);

  /// Stopping this close to the end counts as having seen it all.
  static const Duration _nearlyDone = Duration(seconds: 5);

  VideoPlayerController? _player;
  late TvLibrary _library;
  late final Timer _timer;
  Timer? _hideControls;
  double _volume = 1;
  bool _started = false;
  bool _controls = true;
  bool _failed = false;
  bool _leaving = false;
  bool _asleep = false;

  /// The opening plays first while a parent's video gets ready, unless the
  /// child goes on in the middle. It is not TV time.
  bool _intro = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(_tick, (_) => _onTick());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _library = AppServices.of(context).tv;
    _asleep = PlayTimeScope.sleepingOf(context);
    if (_asleep) unawaited(_pause());
    if (_started) return;
    _started = true;
    _intro =
        widget.video is AddedVideo &&
        _library.positionOf(widget.video) == Duration.zero;
    _volume = AppServices.of(context).settings.parent.sound ? 1 : 0;
    unawaited(_open());
  }

  Future<void> _open() async {
    try {
      final player = await _library.open(widget.video);
      if (!mounted) return await player.dispose();
      _player = player;
      await player.initialize().timeout(_openTime);
      if (!mounted) return;
      await player.setVolume(_volume);
      final from = _library.positionOf(widget.video);
      if (from > Duration.zero && from < player.value.duration) {
        await player.seekTo(from);
      }
      if (!mounted) return;
      player.addListener(_onPlayer);
      setState(() {});
      if (!_asleep && !_intro) await _play();
    } catch (e) {
      debugPrint('Cannot play ${widget.video.id}: $e');
      _fail();
    }
  }

  void _fail() {
    if (!mounted || _failed) return;
    setState(() => _failed = true);
    if (!_intro) _sayFailed();
  }

  void _sayFailed() {
    final l10n = AppLocalizations.of(context);
    unawaited(sayTvLine(context, l10n.tvCantPlay, 'tvCantPlay'));
  }

  void _onIntroDone() {
    if (!mounted) return;
    setState(() => _intro = false);
    if (_failed) {
      _sayFailed();
    } else if (!_asleep && (_player?.value.isInitialized ?? false)) {
      unawaited(_play());
    }
  }

  void _onPlayer() {
    final value = _player!.value;
    if (value.hasError) {
      _fail();
    } else if (value.isCompleted) {
      _leave();
    }
  }

  void _onTick() {
    final value = _player?.value;
    if (value == null || !value.isPlaying || value.isBuffering) return;
    unawaited(widget.time.watched(_tick));
    if (widget.time.isTimeUp) _leave();
  }

  /// Back to the shelf, which says goodbye if the time is up.
  void _leave() {
    if (_leaving || !mounted) return;
    _leaving = true;
    Navigator.of(context).pop();
  }

  Future<void> _play() async {
    await _player?.play();
    // Not awaited: the video must not wait for the system to answer.
    unawaited(_keepScreenOn(true));
    _showControls();
  }

  Future<void> _pause() async {
    await _player?.pause();
    unawaited(_keepScreenOn(false));
    _hideControls?.cancel();
    if (mounted) setState(() => _controls = true);
  }

  Future<void> _keepScreenOn(bool on) async {
    try {
      await WakelockPlus.toggle(enable: on);
    } catch (e) {
      debugPrint('Screen may turn off: $e');
    }
  }

  void _showControls() {
    if (!mounted) return;
    setState(() => _controls = true);
    _hideControls?.cancel();
    _hideControls = Timer(_controlsStay, () {
      if (mounted && (_player?.value.isPlaying ?? false)) {
        setState(() => _controls = false);
      }
    });
  }

  void _onTapScreen() {
    if (_controls && (_player?.value.isPlaying ?? false)) {
      _hideControls?.cancel();
      setState(() => _controls = false);
    } else {
      _showControls();
    }
  }

  @override
  void dispose() {
    _timer.cancel();
    _hideControls?.cancel();
    final player = _player;
    if (player != null) {
      final value = player.value;
      if (value.isInitialized) {
        final done =
            value.isCompleted || value.position >= value.duration - _nearlyDone;
        unawaited(
          _library.savePosition(
            widget.video,
            done ? Duration.zero : value.position,
          ),
        );
      }
      player.removeListener(_onPlayer);
      unawaited(player.dispose());
    }
    unawaited(widget.time.save());
    unawaited(_keepScreenOn(false));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_intro) {
      return Scaffold(
        body: TvIntro(onDone: _onIntroDone, volume: _volume),
      );
    }
    final l10n = AppLocalizations.of(context);
    final player = _player;
    final ready = !_failed && player != null && player.value.isInitialized;
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (ready)
            GestureDetector(
              key: const ValueKey('tv_screen'),
              behavior: HitTestBehavior.opaque,
              excludeFromSemantics: true,
              onTap: _onTapScreen,
              child: Center(
                child: AspectRatio(
                  aspectRatio: player.value.aspectRatio,
                  child: VideoPlayer(player),
                ),
              ),
            )
          else if (_failed)
            Center(
              child: Semantics(
                label: l10n.tvCantPlay,
                child: const FittedBox(
                  child: YakoImage(YakoPose.thinking, height: 280),
                ),
              ),
            )
          else
            const Center(child: CircularProgressIndicator(color: Colors.white)),
          if (ready && _controls) ...[
            Center(child: _playButton(l10n, player)),
            PositionedDirectional(
              start: 24,
              end: 24,
              bottom: 24,
              child: SafeArea(child: _Progress(player)),
            ),
          ],
          // Always there, so a child can leave at any time.
          PositionedDirectional(
            top: 12,
            start: 12,
            child: SafeArea(
              child: AnimatedOpacity(
                opacity: _controls || !ready ? 1 : 0.35,
                duration: const Duration(milliseconds: 200),
                child: BigRoundButton(
                  icon: Icons.arrow_back_rounded,
                  label: l10n.tvBack,
                  color: YakoColors.olive,
                  onPressed: _leave,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _playButton(AppLocalizations l10n, VideoPlayerController player) =>
      ValueListenableBuilder(
        valueListenable: player,
        builder: (context, value, _) => BigRoundButton(
          key: const ValueKey('tv_play_pause'),
          icon: value.isPlaying
              ? Icons.pause_rounded
              : Icons.play_arrow_rounded,
          label: value.isPlaying ? l10n.tvPause : l10n.tvPlay,
          color: YakoColors.terracotta,
          size: 120,
          onPressed: value.isPlaying ? _pause : _play,
        ),
      );
}

/// How much of the video is left. Only to look at: a small child can't skip
/// by accident.
class _Progress extends StatelessWidget {
  const _Progress(this.player);

  final VideoPlayerController player;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: ValueListenableBuilder(
      valueListenable: player,
      builder: (context, value, _) {
        final total = value.duration.inMilliseconds;
        return LinearProgressIndicator(
          value: total == 0
              ? 0
              : (value.position.inMilliseconds / total).clamp(0, 1).toDouble(),
          minHeight: 12,
          borderRadius: BorderRadius.circular(6),
          color: YakoColors.terracotta,
          backgroundColor: Colors.white30,
        );
      },
    ),
  );
}
