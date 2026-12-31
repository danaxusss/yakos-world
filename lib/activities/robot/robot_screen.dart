import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_services.dart';
import '../../app/theme.dart';
import '../../audio/sounds.dart';
import '../../audio/voice.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../widgets/big_round_button.dart';
import '../../widgets/micro_motion.dart';
import '../../widgets/motion_prefs.dart';
import '../../widgets/picture_art.dart';
import '../../widgets/prop_picture.dart';
import '../../widgets/yako_image.dart';
import 'robot_path.dart';
import '../../rewards/celebration.dart';

const Color _bipColor = Color(0xFF6B5CA5);

/// Reusable robot screen: guide Bip the robot to the star on a small grid.
/// The pack's mode decides how: drive (arrow moves at once), plan (build a
/// row of arrows, then play), fix (change the wrong arrow, then play) or
/// collect (plan a row that picks up every star).
class RobotScreen extends StatefulWidget {
  const RobotScreen({super.key, required this.packName, this.stepTime});

  /// File name under `assets/content/robot/`, without `.json`.
  final String packName;

  /// Time per step when Bip runs a row of arrows.
  final Duration? stepTime;

  @override
  State<RobotScreen> createState() => _RobotScreenState();
}

class _RobotScreenState extends State<RobotScreen> {
  RobotPack? _pack;
  int _index = 0;
  late Point<int> _bip;
  Set<Point<int>> _collected = {};
  List<RobotMove> _program = [];
  bool _running = false;
  int _step = -1;

  /// The arrow Bip bumped on in the last run; stays lit until the row
  /// changes or runs again, so the child sees which arrow to fix.
  int _failedAt = -1;

  /// Which way Bip last moved, so he leans that way.
  RobotMove? _facing;

  /// Counts bumps; each new value plays Bip's bump wobble toward [_bumpDir].
  int _bumps = 0;
  RobotMove? _bumpDir;
  bool _finished = false;
  bool _solved = false;
  String _sessionId = '';
  YakoPose _yako = YakoPose.tablet;
  Timer? _timer;

  AppServices get _services => AppServices.of(context);
  String get _lang => Localizations.localeOf(context).languageCode;
  RobotLevel get _level => _pack!.levels[_index];
  RobotMode get _mode => _pack!.mode;
  Duration get _stepTime =>
      widget.stepTime ?? const Duration(milliseconds: 450);

  @override
  void initState() {
    super.initState();
    RobotPack.load(widget.packName).then((pack) {
      if (!mounted) return;
      _pack = pack;
      _restart();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _say(String text, List<String> clips) =>
      _services.voice.say(Utterance(text, clips: clips), language: _lang);

  String _ui(String key) => 'assets/audio/$_lang/ui/$key.mp3';

  String _instructionKey() => switch (_mode) {
    RobotMode.drive => 'robotDriveInstruction',
    RobotMode.plan => 'robotPlanInstruction',
    RobotMode.fix => 'robotFixInstruction',
    RobotMode.collect => 'gamesBRobotCollectInstruction',
  };

  String _instruction(AppLocalizations l10n) => switch (_mode) {
    RobotMode.drive => l10n.robotDriveInstruction,
    RobotMode.plan => l10n.robotPlanInstruction,
    RobotMode.fix => l10n.robotFixInstruction,
    RobotMode.collect => l10n.gamesBRobotCollectInstruction,
  };

  void _sayInstruction() {
    final l10n = AppLocalizations.of(context);
    _say(_instruction(l10n), [_ui(_instructionKey())]);
  }

  void _restart() {
    _sessionId = DateTime.now().microsecondsSinceEpoch.toString();
    _index = 0;
    _finished = false;
    _load();
    _sayInstruction();
  }

  void _load() {
    _timer?.cancel();
    setState(() {
      _bip = _level.start;
      _collected = {};
      _program = List.of(_level.program);
      _running = false;
      _solved = false;
      _step = -1;
      _failedAt = -1;
      _facing = null;
      _bumpDir = null;
      _yako = YakoPose.tablet;
    });
  }

  void _record(bool correct) => unawaited(
    _services.db.recordAttempt(
      profileId: _services.settings.activeProfile?.id,
      skillId: 'coding.${_pack!.id}.${_level.id}',
      sessionId: _sessionId,
      correct: correct,
    ),
  );

  void _success() {
    _record(true);
    final l10n = AppLocalizations.of(context);
    final last = _index == _pack!.levels.length - 1;
    _say(last ? l10n.celebration : l10n.praiseGreat, [
      _ui(last ? 'celebration' : 'praiseGreat'),
    ]);
    if (last) unawaited(celebrateFinish(context));
    setState(() {
      _solved = true;
      _yako = last ? YakoPose.jumping : YakoPose.laughing;
    });
    _timer = Timer(const Duration(milliseconds: 1800), () {
      if (!mounted) return;
      if (last) {
        setState(() => _finished = true);
      } else {
        _index++;
        _load();
      }
    });
  }

  // Drive mode: the arrow moves Bip now.
  void _drive(RobotMove move) {
    if (_solved) return;
    final next = move.from(_bip);
    if (!_level.isOpen(next)) {
      _services.sounds.play(Sfx.tryAgain);
      setState(() {
        _yako = YakoPose.surprised;
        _bumpDir = move;
        _bumps++;
      });
      return;
    }
    setState(() {
      _bip = next;
      _facing = move;
      _yako = YakoPose.happy;
    });
    _pickUp(next);
    if (_level.targets.every((t) => t == next || _collected.contains(t))) {
      _success();
    }
  }

  /// Bip picks up a star on [cell], with a twinkle.
  void _pickUp(Point<int> cell) {
    if (!_level.stars.contains(cell) || _collected.contains(cell)) return;
    _services.sounds.play(Sfx.star);
    setState(() => _collected = {..._collected, cell});
  }

  // Plan and collect modes: add an arrow to the row.
  void _add(RobotMove move) {
    if (_running || _solved || _program.length >= _level.maxCards) return;
    setState(() {
      _program.add(move);
      _failedAt = -1;
      _yako = YakoPose.tablet;
    });
  }

  // Plan mode removes the tapped arrow; fix mode turns it.
  void _tapCard(int i) {
    if (_running || _solved) return;
    setState(() {
      _failedAt = -1;
      if (_mode == RobotMode.fix) {
        _program[i] = _program[i].next;
      } else {
        _program.removeAt(i);
      }
      _yako = YakoPose.tablet;
    });
  }

  void _play() {
    if (_running || _solved || _program.isEmpty) return;
    final run = runProgram(_level, _program);
    setState(() {
      _running = true;
      _step = 0;
      _failedAt = -1;
      _facing = null;
      _bip = run.path.first;
      _yako = YakoPose.tablet;
    });
    var i = 0;
    _timer = Timer.periodic(_stepTime, (t) {
      if (!mounted) return t.cancel();
      i++;
      if (i < run.path.length) {
        setState(() {
          _bip = run.path[i];
          _step = i - 1;
          _facing = _program[i - 1];
        });
        _pickUp(run.path[i]);
        return;
      }
      t.cancel();
      setState(() {
        _running = false;
        _step = -1;
      });
      if (run.reachedGoal) {
        _success();
      } else {
        _record(false);
        final l10n = AppLocalizations.of(context);
        _say(l10n.robotTryAgain, [_ui('robotTryAgain')]);
        // Only a bump points at one arrow; a row that stops short has no
        // single wrong arrow.
        final failedAt = run.bumped ? run.path.length - 1 : -1;
        setState(() {
          _yako = YakoPose.tryAgain;
          _failedAt = failedAt;
          if (run.bumped) {
            _bumpDir = _program[failedAt];
            _bumps++;
          }
        });
        _timer = Timer(const Duration(milliseconds: 1200), () {
          if (!mounted) return;
          setState(() {
            _bip = _level.start;
            _collected = {};
            _facing = null;
          });
        });
      }
    });
  }

  /// Below this height (a phone held sideways) the board sits beside the
  /// arrows so its cells stay big.
  static const double _shortHeight = 500;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final pack = _pack;
    return Scaffold(
      body: SafeArea(
        child: pack == null
            ? const SizedBox.expand()
            : LayoutBuilder(
                builder: (context, c) => c.maxHeight < _shortHeight
                    ? _shortLayout(l10n, pack, c)
                    : _tallLayout(l10n, pack),
              ),
      ),
    );
  }

  Widget _homeButton(AppLocalizations l10n) => BigRoundButton(
    icon: Icons.home_rounded,
    label: l10n.homeButton,
    color: YakoColors.olive,
    onPressed: () {
      _services.voice.stop();
      Navigator.of(context).pop();
    },
  );

  Widget _repeatButton(AppLocalizations l10n) => BigRoundButton(
    icon: _finished ? Icons.replay_rounded : Icons.volume_up_rounded,
    label: _finished ? l10n.playAgainButton : l10n.repeatButton,
    color: YakoColors.terracotta,
    onPressed: _finished ? _restart : _sayInstruction,
  );

  Widget _grid(RobotPack pack) => RobotGrid(
    key: ValueKey('${pack.id}-$_index-$_sessionId'),
    level: _level,
    bip: _bip,
    collected: _collected,
    stepTime: _stepTime,
    facing: _facing,
    bumps: _bumps,
    bumpDirection: _bumpDir,
    cheering: _solved,
  );

  Widget? _programRow(AppLocalizations l10n) => _mode == RobotMode.drive
      ? null
      : _ProgramRow(
          program: _program,
          slots: _mode == RobotMode.fix ? _program.length : _level.maxCards,
          active: _running ? _step : -1,
          failed: _failedAt,
          onTap: _tapCard,
          labelFor: (m) => _moveLabel(l10n, m),
        );

  Widget _palette(AppLocalizations l10n, {double spacing = 12}) {
    // Once the last level is done the arrows rest, so the child looks at the
    // big Play again button instead.
    return IgnorePointer(
      ignoring: _finished,
      child: AnimatedOpacity(
        opacity: _finished ? 0.35 : 1,
        duration: const Duration(milliseconds: 300),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: spacing,
            runSpacing: spacing,
            children: [
              if (_mode != RobotMode.fix)
                for (final m in RobotMove.values)
                  _ArrowCard(
                    move: m,
                    label: _moveLabel(l10n, m),
                    onTap: () => _mode == RobotMode.drive ? _drive(m) : _add(m),
                  ),
              if (_mode != RobotMode.drive)
                BigRoundButton(
                  key: const ValueKey('robotPlay'),
                  icon: Icons.play_arrow_rounded,
                  label: l10n.robotPlayButton,
                  color: YakoColors.olive,
                  onPressed: _play,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tallLayout(AppLocalizations l10n, RobotPack pack) {
    final program = _programRow(l10n);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _homeButton(l10n),
              Expanded(child: Center(child: YakoImage(_yako, height: 110))),
              _repeatButton(l10n),
            ],
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Center(child: _grid(pack)),
          ),
        ),
        ?program,
        Padding(padding: const EdgeInsets.all(12), child: _palette(l10n)),
      ],
    );
  }

  /// Phone held sideways: buttons and Yako in a rail, the board in the
  /// middle, the arrow row and the arrows on the other side.
  Widget _shortLayout(AppLocalizations l10n, RobotPack pack, BoxConstraints c) {
    final program = _programRow(l10n);
    // Room for five cards a row, or the four arrows and Play in one row.
    final side = min(424.0, c.maxWidth * 0.5);
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 92,
            child: Column(
              children: [
                _homeButton(l10n),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: FittedBox(child: YakoImage(_yako, height: 110)),
                  ),
                ),
                _repeatButton(l10n),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Center(child: _grid(pack)),
            ),
          ),
          SizedBox(
            width: side,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (program != null)
                  Flexible(child: SingleChildScrollView(child: program)),
                const SizedBox(height: 10),
                _palette(l10n, spacing: 8),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

String _moveLabel(AppLocalizations l10n, RobotMove m) => switch (m) {
  RobotMove.up => l10n.robotUp,
  RobotMove.down => l10n.robotDown,
  RobotMove.left => l10n.robotLeft,
  RobotMove.right => l10n.robotRight,
};

IconData _arrowIcon(RobotMove m) => switch (m) {
  RobotMove.up => Icons.north_rounded,
  RobotMove.down => Icons.south_rounded,
  RobotMove.left => Icons.west_rounded,
  RobotMove.right => Icons.east_rounded,
};

/// A big arrow card (at least 72 logical px). [failed] lights it red-orange
/// and gives it a little shake: Bip bumped on this arrow.
class _ArrowCard extends StatelessWidget {
  const _ArrowCard({
    required this.move,
    required this.label,
    required this.onTap,
    this.highlight = false,
    this.failed = false,
  });

  final RobotMove move;
  final String label;
  final VoidCallback onTap;
  final bool highlight;
  final bool failed;

  static const Color _failedColor = Color(0xFFE8743B);

  @override
  Widget build(BuildContext context) {
    final card = SizedBox.square(
      dimension: minTouchTarget,
      child: Material(
        color: failed
            ? _failedColor
            : highlight
            ? const Color(0xFFD9A441)
            : _bipColor,
        borderRadius: BorderRadius.circular(18),
        elevation: 3,
        child: InkWell(
          key: ValueKey('arrow-${move.name}'),
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Icon(_arrowIcon(move), color: Colors.white, size: 44),
        ),
      ),
    );
    return Semantics(
      button: true,
      label: label,
      child: failed && !reduceMotionOf(context)
          ? TweenAnimationBuilder<double>(
              key: const ValueKey('arrowFailed'),
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 500),
              builder: (context, t, child) => Transform.translate(
                offset: Offset(sin(t * pi * 4) * 6 * (1 - t), 0),
                child: child,
              ),
              child: card,
            )
          : card,
    );
  }
}

/// The row of arrows Bip will run, in reading order. Empty slots show how
/// many arrows fit. Always left to right, like the board and the arrows, so
/// the lit arrow travels the same way Bip does.
class _ProgramRow extends StatelessWidget {
  const _ProgramRow({
    required this.program,
    required this.slots,
    required this.active,
    required this.failed,
    required this.onTap,
    required this.labelFor,
  });

  final List<RobotMove> program;
  final int slots;
  final int active;
  final int failed;
  final void Function(int index) onTap;
  final String Function(RobotMove) labelFor;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Container(
        key: const ValueKey('robotProgram'),
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < max(slots, program.length); i++)
              if (i < program.length)
                _ArrowCard(
                  move: program[i],
                  label: labelFor(program[i]),
                  highlight: i == active,
                  failed: i == failed,
                  onTap: () => onTap(i),
                )
              else
                Container(
                  width: minTouchTarget,
                  height: minTouchTarget,
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: const Color(0xFFD8CBB0),
                      width: 3,
                    ),
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

/// The grid: path tiles, rocks, the star and Bip. Always laid out left to
/// right so the arrows match what the child sees.
class RobotGrid extends StatelessWidget {
  const RobotGrid({
    super.key,
    required this.level,
    required this.bip,
    this.collected = const {},
    this.stepTime = const Duration(milliseconds: 450),
    this.facing,
    this.bumps = 0,
    this.bumpDirection,
    this.cheering = false,
  });

  final RobotLevel level;
  final Point<int> bip;

  /// Stars Bip has picked up: they pop away with a sparkle.
  final Set<Point<int>> collected;
  final Duration stepTime;

  /// Which way Bip last moved; he leans that way.
  final RobotMove? facing;

  /// Each new value plays a bump toward [bumpDirection].
  final int bumps;
  final RobotMove? bumpDirection;

  /// Bip cheers (the level is solved).
  final bool cheering;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: AspectRatio(
        aspectRatio: level.cols / level.rows,
        child: LayoutBuilder(
          builder: (context, c) {
            final cell = min(c.maxWidth / level.cols, c.maxHeight / level.rows);
            Widget at(Point<int> p, Widget child) => Positioned(
              left: p.x * cell,
              top: p.y * cell,
              width: cell,
              height: cell,
              child: Padding(
                padding: EdgeInsets.all(cell * 0.05),
                child: child,
              ),
            );
            final atGoal = level.goal == bip;
            return Stack(
              clipBehavior: Clip.none,
              children: [
                // Every cell is a wooden floor tile; rocks are crates on it.
                for (var y = 0; y < level.rows; y++)
                  for (var x = 0; x < level.cols; x++)
                    at(
                      Point(x, y),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(cell * 0.18),
                        child: _boardPicture(
                          propPath('robot_floor'),
                          fit: BoxFit.fill,
                          fallback: const ColoredBox(color: Color(0xFFFFF8EA)),
                        ),
                      ),
                    ),
                for (final r in level.rocks)
                  at(
                    r,
                    _boardPicture(
                      propPath('robot_crate'),
                      fallback: DecoratedBox(
                        decoration: BoxDecoration(
                          color: const Color(0xFF9C8466),
                          borderRadius: BorderRadius.circular(cell * 0.18),
                        ),
                        child: Center(
                          child: Icon(
                            Icons.landscape_rounded,
                            color: const Color(0xFF6E5A44),
                            size: cell * 0.6,
                          ),
                        ),
                      ),
                    ),
                  ),
                if (level.goal case final goal?)
                  at(
                    goal,
                    // When Bip arrives the charging pad grows into a glow
                    // behind him and sparkles.
                    SparkleBurst(
                      trigger: atGoal ? 1 : 0,
                      child: AnimatedScale(
                        scale: atGoal ? 1.2 : 1,
                        duration: const Duration(milliseconds: 500),
                        curve: Curves.elasticOut,
                        child: SizedBox.square(
                          key: const ValueKey('robotStar'),
                          dimension: cell * 0.9,
                          child: _boardPicture(
                            propPath('robot_goal'),
                            fallback: Icon(
                              Icons.star_rounded,
                              color: const Color(0xFFD9A441),
                              size: cell * 0.75,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                for (final star in level.stars)
                  at(
                    star,
                    SparkleBurst(
                      trigger: collected.contains(star) ? 1 : 0,
                      child: AnimatedScale(
                        key: ValueKey('robotStar-${star.x}-${star.y}'),
                        scale: collected.contains(star) ? 0 : 1,
                        duration: stepTime * 0.8,
                        curve: Curves.easeInBack,
                        child: Center(
                          child: PictureArt(
                            picturePath('art_stamps', 'star'),
                            size: cell * 0.6,
                            fallback: Icons.star_rounded,
                            fallbackColor: const Color(0xFFD9A441),
                          ),
                        ),
                      ),
                    ),
                  ),
                AnimatedPositioned(
                  duration: stepTime * 0.8,
                  curve: Curves.easeInOut,
                  left: bip.x * cell,
                  top: bip.y * cell,
                  width: cell,
                  height: cell,
                  child: BipSprite(
                    key: const ValueKey('bip'),
                    cell: bip,
                    facing: facing,
                    bumps: bumps,
                    bumpDirection: bumpDirection,
                    cheering: cheering,
                    hopTime: stepTime * 0.8,
                    size: cell * 0.85,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// A board picture (floor, crate, charging pad) that falls back to its old
/// code drawing if the picture is missing.
Widget _boardPicture(
  String asset, {
  required Widget fallback,
  BoxFit fit = BoxFit.contain,
}) => Image.asset(
  asset,
  fit: fit,
  width: double.infinity,
  height: double.infinity,
  filterQuality: FilterQuality.medium,
  excludeFromSemantics: true,
  errorBuilder: (_, _, _) => fallback,
);

/// Bip on the board: hops on each step, leans the way he moves, nudges
/// toward a rock or wall and springs back on a bump, and cheers on a win.
/// Still when the platform asks for reduced motion.
class BipSprite extends StatefulWidget {
  const BipSprite({
    super.key,
    required this.cell,
    required this.size,
    this.facing,
    this.bumps = 0,
    this.bumpDirection,
    this.cheering = false,
    this.hopTime = const Duration(milliseconds: 360),
  });

  final Point<int> cell;
  final double size;
  final RobotMove? facing;
  final int bumps;
  final RobotMove? bumpDirection;
  final bool cheering;
  final Duration hopTime;

  static const Duration bumpTime = Duration(milliseconds: 320);

  /// Picture for the pose.
  static String asset({required bool cheering}) =>
      'assets/characters/friends/bip_${cheering ? 'cheering' : 'standing'}.png';

  @override
  State<BipSprite> createState() => _BipSpriteState();
}

class _BipSpriteState extends State<BipSprite> with TickerProviderStateMixin {
  late final AnimationController _hop = AnimationController(
    vsync: this,
    duration: widget.hopTime,
  );
  late final AnimationController _bump = AnimationController(
    vsync: this,
    duration: BipSprite.bumpTime,
  );

  @override
  void didUpdateWidget(BipSprite old) {
    super.didUpdateWidget(old);
    if (reduceMotionOf(context)) return;
    if (old.cell != widget.cell) {
      _hop.duration = widget.hopTime;
      _hop.forward(from: 0);
    }
    if (old.bumps != widget.bumps) _bump.forward(from: 0);
  }

  @override
  void dispose() {
    _hop.dispose();
    _bump.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lean = switch (widget.facing) {
      RobotMove.left => -0.12,
      RobotMove.right => 0.12,
      _ => 0.0,
    };
    final image = Image.asset(
      BipSprite.asset(cheering: widget.cheering),
      // The robot of this game is always Bip, also when the child plays as him.
      bundle: rootBundle,
      height: widget.size,
      fit: BoxFit.contain,
      gaplessPlayback: true,
    );
    return Center(
      child: AnimatedBuilder(
        animation: Listenable.merge([_hop, _bump]),
        child: image,
        builder: (context, child) {
          final h = _hop.value;
          final b = _bump.value;
          // A small arc up and down, with a squash as he lands.
          final hop = _hop.isAnimating ? sin(h * pi) : 0.0;
          final land = h > 0.8 && _hop.isAnimating
              ? sin((h - 0.8) / 0.2 * pi)
              : 0.0;
          // Out toward the obstacle and back, wobbling.
          final push = _bump.isAnimating ? sin(b * pi) : 0.0;
          final dir = widget.bumpDirection;
          final wobble = _bump.isAnimating
              ? sin(b * pi * 3) * 0.18 * (1 - b)
              : 0.0;
          return Transform.translate(
            offset: Offset(
              (dir?.dx ?? 0) * push * widget.size * 0.18,
              (dir?.dy ?? 0) * push * widget.size * 0.18 -
                  hop * widget.size * 0.16,
            ),
            child: Transform.rotate(
              angle: lean * (widget.cheering ? 0 : 1) + wobble,
              child: Transform.scale(
                scaleX: 1 + land * 0.08,
                scaleY: 1 - land * 0.1,
                alignment: Alignment.bottomCenter,
                child: child,
              ),
            ),
          );
        },
      ),
    );
  }
}
