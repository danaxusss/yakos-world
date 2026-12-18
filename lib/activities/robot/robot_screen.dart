import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../app/app_services.dart';
import '../../app/theme.dart';
import '../../audio/sounds.dart';
import '../../audio/voice.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../widgets/big_round_button.dart';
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
  bool _finished = false;
  bool _solved = false;
  String _sessionId = '';
  YakoPose _yako = YakoPose.curious;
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
      _yako = YakoPose.curious;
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
      setState(() => _yako = YakoPose.surprised);
      return;
    }
    setState(() {
      _bip = next;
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
      _yako = YakoPose.thinking;
    });
  }

  // Plan mode removes the tapped arrow; fix mode turns it.
  void _tapCard(int i) {
    if (_running || _solved) return;
    setState(() {
      if (_mode == RobotMode.fix) {
        _program[i] = _program[i].next;
      } else {
        _program.removeAt(i);
      }
      _yako = YakoPose.thinking;
    });
  }

  void _play() {
    if (_running || _solved || _program.isEmpty) return;
    final run = runProgram(_level, _program);
    setState(() {
      _running = true;
      _step = 0;
      _bip = run.path.first;
      _yako = YakoPose.curious;
    });
    var i = 0;
    _timer = Timer.periodic(_stepTime, (t) {
      if (!mounted) return t.cancel();
      i++;
      if (i < run.path.length) {
        setState(() {
          _bip = run.path[i];
          _step = i - 1;
        });
        _pickUp(run.path[i]);
        return;
      }
      t.cancel();
      setState(() => _running = false);
      if (run.reachedGoal) {
        _success();
      } else {
        _record(false);
        final l10n = AppLocalizations.of(context);
        _say(l10n.robotTryAgain, [_ui('robotTryAgain')]);
        setState(() {
          _yako = YakoPose.thinking;
          _step = run.bumped ? run.path.length - 1 : -1;
        });
        _timer = Timer(const Duration(milliseconds: 1200), () {
          if (!mounted) return;
          setState(() {
            _bip = _level.start;
            _collected = {};
            _step = -1;
          });
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final pack = _pack;
    return Scaffold(
      body: SafeArea(
        child: pack == null
            ? const SizedBox.expand()
            : Column(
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
                          child: Center(child: YakoImage(_yako, height: 110)),
                        ),
                        BigRoundButton(
                          icon: _finished
                              ? Icons.replay_rounded
                              : Icons.volume_up_rounded,
                          label: _finished
                              ? l10n.playAgainButton
                              : l10n.repeatButton,
                          color: YakoColors.terracotta,
                          onPressed: _finished ? _restart : _sayInstruction,
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Center(
                        child: RobotGrid(
                          key: ValueKey('${pack.id}-$_index-$_sessionId'),
                          level: _level,
                          bip: _bip,
                          collected: _collected,
                          stepTime: _stepTime,
                        ),
                      ),
                    ),
                  ),
                  if (_mode != RobotMode.drive)
                    _ProgramRow(
                      program: _program,
                      slots: _mode == RobotMode.fix
                          ? _program.length
                          : _level.maxCards,
                      active: _running ? _step : -1,
                      onTap: _tapCard,
                      labelFor: (m) => _moveLabel(l10n, m),
                    ),
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Directionality(
                      textDirection: TextDirection.ltr,
                      child: Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          if (_mode != RobotMode.fix)
                            for (final m in RobotMove.values)
                              _ArrowCard(
                                move: m,
                                label: _moveLabel(l10n, m),
                                onTap: () => _mode == RobotMode.drive
                                    ? _drive(m)
                                    : _add(m),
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
                ],
              ),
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

/// A big arrow card (at least 72 logical px).
class _ArrowCard extends StatelessWidget {
  const _ArrowCard({
    required this.move,
    required this.label,
    required this.onTap,
    this.highlight = false,
  });

  final RobotMove move;
  final String label;
  final VoidCallback onTap;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: SizedBox.square(
        dimension: minTouchTarget,
        child: Material(
          color: highlight ? const Color(0xFFD9A441) : _bipColor,
          borderRadius: BorderRadius.circular(18),
          elevation: 3,
          child: InkWell(
            key: ValueKey('arrow-${move.name}'),
            borderRadius: BorderRadius.circular(18),
            onTap: onTap,
            child: Icon(_arrowIcon(move), color: Colors.white, size: 44),
          ),
        ),
      ),
    );
  }
}

/// The row of arrows Bip will run, in reading order. Empty slots show how
/// many arrows fit.
class _ProgramRow extends StatelessWidget {
  const _ProgramRow({
    required this.program,
    required this.slots,
    required this.active,
    required this.onTap,
    required this.labelFor,
  });

  final List<RobotMove> program;
  final int slots;
  final int active;
  final void Function(int index) onTap;
  final String Function(RobotMove) labelFor;

  @override
  Widget build(BuildContext context) {
    return Container(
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
                onTap: () => onTap(i),
              )
            else
              Container(
                width: minTouchTarget,
                height: minTouchTarget,
                decoration: BoxDecoration(
                  border: Border.all(color: const Color(0xFFD8CBB0), width: 3),
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
        ],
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
  });

  final RobotLevel level;
  final Point<int> bip;

  /// Stars Bip has picked up: they pop away.
  final Set<Point<int>> collected;
  final Duration stepTime;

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
            return Stack(
              children: [
                for (var y = 0; y < level.rows; y++)
                  for (var x = 0; x < level.cols; x++)
                    at(
                      Point(x, y),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: level.rocks.contains(Point(x, y))
                              ? const Color(0xFF9C8466)
                              : const Color(0xFFFFF8EA),
                          borderRadius: BorderRadius.circular(cell * 0.18),
                        ),
                      ),
                    ),
                for (final r in level.rocks)
                  at(
                    r,
                    Icon(
                      Icons.landscape_rounded,
                      color: const Color(0xFF6E5A44),
                      size: cell * 0.6,
                    ),
                  ),
                if (level.goal case final goal?)
                  at(
                    goal,
                    Icon(
                      Icons.star_rounded,
                      key: const ValueKey('robotStar'),
                      color: const Color(0xFFD9A441),
                      size: cell * 0.75,
                    ),
                  ),
                for (final star in level.stars)
                  at(
                    star,
                    AnimatedScale(
                      key: ValueKey('robotStar-${star.x}-${star.y}'),
                      scale: collected.contains(star) ? 0 : 1,
                      duration: stepTime * 0.8,
                      curve: Curves.easeInBack,
                      child: Icon(
                        Icons.star_rounded,
                        color: const Color(0xFFD9A441),
                        size: cell * 0.6,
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
                  child: Icon(
                    Icons.smart_toy_rounded,
                    key: const ValueKey('bip'),
                    color: _bipColor,
                    size: cell * 0.7,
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
