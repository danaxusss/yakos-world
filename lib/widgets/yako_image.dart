import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app/app_services.dart';
import '../audio/sounds.dart';

import 'micro_motion.dart';
import 'yako_motion.dart';

export 'yako_motion.dart';

/// Yako's poses and expressions from `assets/characters/yako/`.
///
/// Still images moved in code for now; a Rive file replaces them once the
/// animator delivers one (the motions are the Rive triggers).
enum YakoPose {
  waving('pose_waving', reaction: YakoMotion.wave),
  jumping('pose_jumping', reaction: YakoMotion.celebrate, sound: Sfx.celebrate),
  clapping('pose_clapping', reaction: YakoMotion.celebrate, sound: Sfx.star),
  pointing('pose_pointing', reaction: YakoMotion.encourage),
  listening('learning_listening', rest: YakoMotion.think),
  counting('learning_counting', rest: YakoMotion.think),
  drawing('learning_drawing', rest: YakoMotion.think),
  reading('learning_reading', rest: YakoMotion.think),
  happy('expression_happy', reaction: YakoMotion.encourage),
  thinking('expression_thinking', rest: YakoMotion.think, sound: Sfx.tryAgain),
  curious('expression_curious', rest: YakoMotion.think),
  laughing(
    'expression_laughing',
    reaction: YakoMotion.celebrate,
    sound: Sfx.correct,
  ),
  proud('expression_proud', reaction: YakoMotion.celebrate, sound: Sfx.star),
  surprised('expression_surprised', reaction: YakoMotion.giggle),
  thumbsUp('pose_thumbs_up', reaction: YakoMotion.encourage),
  highFive('pose_high_five', reaction: YakoMotion.celebrate, sound: Sfx.star),
  sleepy('expression_sleepy'),
  sleeping('life_sleeping'),
  tryAgain(
    'react_try_again',
    reaction: YakoMotion.encourage,
    sound: Sfx.tryAgain,
  ),
  star('react_star', reaction: YakoMotion.celebrate, sound: Sfx.star),
  shh('react_shh', rest: YakoMotion.think),
  pointingUp('pose_pointing_up', reaction: YakoMotion.encourage),
  xylophone('music_xylophone', reaction: YakoMotion.encourage),
  drumming('music_drum', reaction: YakoMotion.encourage),
  singing('music_singing', reaction: YakoMotion.celebrate),
  painting('art_painting', rest: YakoMotion.think),
  searching('play_magnifier', rest: YakoMotion.think),
  puzzle('play_puzzle', rest: YakoMotion.think),
  tower('play_tower', rest: YakoMotion.think),
  tablet('play_robot_tablet', rest: YakoMotion.think),
  boat('world_boat', reaction: YakoMotion.wave),
  balloons('world_balloons', reaction: YakoMotion.encourage),
  binoculars('world_binoculars', rest: YakoMotion.think),
  shopping('world_shopping', reaction: YakoMotion.encourage),
  readingQuran('noor_reading_quran', rest: YakoMotion.think),
  eatingDate('noor_iftar_date'),
  eidGift('noor_eid_gift', reaction: YakoMotion.encourage);

  const YakoPose(
    this.file, {
    this.reaction,
    this.rest = YakoMotion.idle,
    this.sound,
  });
  final String file;

  /// Played when Yako switches to this pose (not when he first appears).
  final Sfx? sound;

  /// Played once when Yako switches to this pose, if set.
  final YakoMotion? reaction;

  /// Played every few seconds while Yako holds this pose.
  final YakoMotion rest;

  String get assetPath => 'assets/characters/yako/$file.png';
}

/// Yako, alive: he reacts when his pose changes, breathes or sways while
/// waiting, and hops when tapped. Motion is off when the platform asks for
/// reduced motion.
class YakoImage extends StatefulWidget {
  const YakoImage(
    this.pose, {
    super.key,
    this.height = 200,
    this.motion,
    this.onTap,
    this.poseSounds = true,
  });

  final YakoPose pose;
  final double height;

  /// Plays this motion instead of the pose's own reaction when the pose (or
  /// this value) changes.
  final YakoMotion? motion;

  /// Whether a pose change plays the pose's sound. Off where Yako only dances
  /// along (free play): a reward sound there would follow every tap.
  final bool poseSounds;

  /// Called when the child taps Yako (he giggles either way).
  final VoidCallback? onTap;

  /// Width over height of Yako's box; every pose fits inside it.
  static const double aspectRatio = 0.85;

  /// Pause between two rest motions.
  static const Duration restPause = Duration(milliseconds: 2600);

  @override
  State<YakoImage> createState() => _YakoImageState();
}

class _YakoImageState extends State<YakoImage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this)
    ..addStatusListener(_onStatus);
  YakoMotion _current = YakoMotion.idle;
  Timer? _restTimer;
  bool _reduceMotion = false;
  bool _started = false;

  /// Bumped on each happy pose change, to play a sparkle burst.
  int _sparkle = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_reduceMotion) {
      _restTimer?.cancel();
      _controller.stop();
      _controller.value = 0;
    } else if (!_started) {
      _started = true;
      _play(widget.motion ?? widget.pose.reaction ?? widget.pose.rest);
    }
  }

  @override
  void didUpdateWidget(YakoImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.pose != widget.pose || oldWidget.motion != widget.motion) {
      final reaction = widget.motion ?? widget.pose.reaction;
      if (reaction != null) _play(reaction);
      final sound = widget.pose.sound;
      if (widget.poseSounds && oldWidget.pose != widget.pose && sound != null) {
        _sound(sound);
      }
      // A right answer (or any happy pose) twinkles.
      if (oldWidget.pose != widget.pose &&
          widget.pose.reaction == YakoMotion.celebrate) {
        _sparkle++;
      }
    }
  }

  void _play(YakoMotion motion) {
    if (_reduceMotion || !mounted) return;
    _restTimer?.cancel();
    _current = motion;
    _controller
      ..duration = motion.duration
      ..forward(from: 0);
  }

  void _sound(Sfx sfx) => AppServices.maybeOf(context)?.sounds.play(sfx);

  void _onStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    _restTimer?.cancel();
    _restTimer = Timer(YakoImage.restPause, () => _play(widget.pose.rest));
  }

  @override
  void dispose() {
    _restTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mirror = Directionality.of(context) == TextDirection.rtl ? -1 : 1;
    // A fixed box, so the layout does not jump when the pose changes and the
    // whole of Yako is a tap target even before his picture has loaded.
    final image = SizedBox(
      height: widget.height,
      width: widget.height * YakoImage.aspectRatio,
      child: SparkleBurst(
        trigger: _sparkle,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          transitionBuilder: (child, animation) =>
              ScaleTransition(scale: animation, child: child),
          child: Image.asset(
            widget.pose.assetPath,
            key: ValueKey(widget.pose),
            height: widget.height,
            fit: BoxFit.contain,
            excludeFromSemantics: true,
          ),
        ),
      ),
    );
    // A Listener, not a GestureDetector, so a screen's own tap handler around
    // Yako still wins the gesture while Yako still giggles.
    final animated = AnimatedBuilder(
      animation: _controller,
      child: image,
      builder: (context, child) {
        final frame = yakoFrame(_current, _controller.value);
        return Transform.translate(
          offset: Offset(0, -frame.lift * widget.height),
          child: Transform(
            alignment: Alignment.bottomCenter,
            transform: Matrix4.identity()
              ..rotateZ(frame.turn * mirror)
              ..scaleByDouble(frame.scaleX, frame.scaleY, 1, 1),
            child: child,
          ),
        );
      },
    );
    final onTap = widget.onTap;
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (_) {
        _play(YakoMotion.giggle);
        _sound(Sfx.giggle);
      },
      child: onTap == null
          ? animated
          : GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onTap,
              child: animated,
            ),
    );
  }
}
