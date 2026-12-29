import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../app/app_services.dart';
import '../../app/theme.dart';
import '../../audio/sounds.dart';
import '../../audio/voice.dart';
import '../../characters/friends.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../rewards/celebration.dart';
import '../../widgets/big_round_button.dart';
import '../../widgets/friend_game_bar.dart';
import 'traffic_jam.dart';
import '../../content/numerals.dart';
import '../../widgets/grow_to_fit.dart';
import '../../widgets/game_frame.dart';

/// How long a dropped vehicle takes to snap into its cell.
const Duration jamSnapTime = Duration(milliseconds: 200);

/// How long the hint slide takes, slow enough to follow with the eyes.
const Duration jamHintTime = Duration(milliseconds: 700);

/// How long the red car takes to drive out of the exit.
const Duration jamExitTime = Duration(milliseconds: 700);

const Color _redCar = Color(0xFFE53935);
const List<Color> _carColors = [
  Color(0xFF43A047),
  Color(0xFF1E88E5),
  Color(0xFFFDD835),
  Color(0xFF8E24AA),
  Color(0xFFFB8C00),
  Color(0xFF00ACC1),
  Color(0xFF6D4C41),
  Color(0xFFEC407A),
  Color(0xFF7CB342),
  Color(0xFF3949AB),
];

/// The settings key holding how many levels a child has open.
String jamUnlockedKey(int? profileId) =>
    'traffic_jam.unlocked.${profileId ?? 0}';

/// "Traffic jam": slide cars and trucks along their lanes to let the red
/// car out (classic sliding-block puzzle; levels and code are our own).
/// Levels unlock in order. No timer and no move limit; big undo, restart
/// and hint buttons.
class TrafficJamScreen extends StatefulWidget {
  const TrafficJamScreen({super.key, this.bundle});

  /// Where the levels are read from; tests can pass their own.
  final AssetBundle? bundle;

  @override
  State<TrafficJamScreen> createState() => _TrafficJamScreenState();
}

class _TrafficJamScreenState extends State<TrafficJamScreen> {
  JamPack? _pack;
  int _unlocked = 1;
  int? _index;
  JamSession? _session;
  String _sessionId = '';
  FriendReaction _reaction = FriendReaction.hello;
  bool _loading = false;
  bool _solved = false;

  /// The vehicle being dragged and how far (in px) along its axis.
  int? _dragging;
  double _dragPx = 0;

  /// The vehicle the hint is moving.
  int? _hinting;
  Timer? _hintTimer;

  AppServices get _services => AppServices.of(context);
  String get _lang => Localizations.localeOf(context).languageCode;
  int? get _profileId => _services.settings.activeProfile?.id;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_pack == null && !_loading) {
      _loading = true;
      unawaited(_load());
    }
  }

  @override
  void dispose() {
    _hintTimer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final pack = await JamPack.load(bundle: widget.bundle);
    final saved = await _services.db.readSetting(jamUnlockedKey(_profileId));
    if (!mounted) return;
    setState(() {
      _pack = pack;
      _unlocked = (int.tryParse(saved ?? '') ?? 1).clamp(1, pack.levels.length);
    });
    _ask();
  }

  void _say(String text, String key) => _services.voice.say(
    Utterance(text, clips: ['assets/audio/$_lang/ui/$key.mp3']),
    language: _lang,
  );

  void _ask() {
    final l10n = AppLocalizations.of(context);
    if (_index == null) {
      _say(l10n.trafficJamPickLevel, 'trafficJamPickLevel');
    } else {
      _say(l10n.trafficJamInstruction, 'trafficJamInstruction');
    }
  }

  void _open(int index) {
    _services.sounds.play(Sfx.tap);
    if (index >= _unlocked) {
      // A locked puzzle still answers the tap, kindly.
      _say(AppLocalizations.of(context).trafficJamLocked, 'trafficJamLocked');
      return;
    }
    _hintTimer?.cancel();
    setState(() {
      _index = index;
      _session = JamSession(_pack!.levels[index]);
      _sessionId = DateTime.now().microsecondsSinceEpoch.toString();
      _solved = false;
      _dragging = null;
      _hinting = null;
      _reaction = _reaction.next(YakoMotion.wave);
    });
    _ask();
  }

  void _toList() {
    _services.sounds.play(Sfx.tap);
    _hintTimer?.cancel();
    setState(() {
      _index = null;
      _session = null;
      _hinting = null;
    });
    _ask();
  }

  void _undo() {
    _services.sounds.play(Sfx.tap);
    if (_solved) return;
    setState(() {
      _session!.undo();
      _hinting = null;
    });
  }

  void _restart() {
    _services.sounds.play(Sfx.tap);
    if (_solved) return;
    setState(() {
      _session!.restart();
      _hinting = null;
    });
  }

  void _hint() {
    _services.sounds.play(Sfx.tap);
    final session = _session!;
    if (_solved || _dragging != null) return;
    final move = session.hint();
    if (move == null) return;
    _services.sounds.play(Sfx.whoosh);
    setState(() {
      _hinting = move.vehicle;
      session.move(move.vehicle, move.to);
      _reaction = _reaction.next(YakoMotion.think);
    });
    _hintTimer?.cancel();
    _hintTimer = Timer(jamHintTime + const Duration(milliseconds: 200), () {
      if (!mounted) return;
      setState(() => _hinting = null);
      _checkSolved();
    });
  }

  void _dragStart(int i) {
    if (_solved || _hinting != null) return;
    _services.sounds.play(Sfx.tap);
    setState(() {
      _dragging = i;
      _dragPx = 0;
    });
  }

  void _dragUpdate(int i, double delta, double cell) {
    if (_dragging != i) return;
    final session = _session!;
    final r = session.range(i);
    final pos = session.state[i];
    setState(() {
      _dragPx = (_dragPx + delta).clamp(
        (r.min - pos) * cell,
        (r.max - pos) * cell,
      );
    });
  }

  void _dragEnd(int i, double cell) {
    if (_dragging != i) return;
    final session = _session!;
    final to = session.state[i] + (_dragPx / cell).round();
    final moved = session.move(i, to);
    setState(() {
      _dragging = null;
      _dragPx = 0;
      if (moved) _reaction = _reaction.next(YakoMotion.giggle);
    });
    if (moved) {
      _services.sounds.play(Sfx.whoosh);
      _checkSolved();
    }
  }

  void _checkSolved() {
    final session = _session!;
    if (_solved || !session.isSolved) return;
    final l10n = AppLocalizations.of(context);
    final index = _index!;
    final unlocked = unlockedAfter(index, _unlocked, _pack!.levels.length);
    unawaited(
      _services.db.writeSetting(jamUnlockedKey(_profileId), '$unlocked'),
    );
    unawaited(
      _services.db.recordAttempt(
        profileId: _profileId,
        skillId: 'logic.traffic_jam',
        sessionId: _sessionId,
        correct: true,
      ),
    );
    _services.sounds.play(Sfx.correct);
    _say(l10n.trafficJamSolved, 'trafficJamSolved');
    unawaited(celebrateFinish(context));
    setState(() {
      _solved = true;
      _unlocked = unlocked;
      _reaction = _reaction.next(YakoMotion.celebrate);
    });
  }

  @override
  Widget build(BuildContext context) {
    final pack = _pack;
    final Widget body;
    if (pack == null) {
      body = const Expanded(child: SizedBox.shrink());
    } else if (_index == null) {
      body = Expanded(
        child: _LevelList(
          count: pack.levels.length,
          unlocked: _unlocked,
          onTap: _open,
        ),
      );
    } else {
      body = Expanded(child: _play());
    }
    return Scaffold(
      backgroundColor: const Color(0xFFE8F3E0),
      body: SafeArea(
        child: GameFrame.friend(
          friendBar: FriendGameBar(
            friend: Friend.qonfod,
            reaction: _reaction,
            friendHeight: 100,
            onRepeat: pack == null ? null : _ask,
          ),
          children: [body],
        ),
      ),
    );
  }

  Widget _play() {
    final l10n = AppLocalizations.of(context);
    final last = _index! + 1 >= _pack!.levels.length;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              BigRoundButton(
                key: const ValueKey('levels'),
                icon: Icons.apps_rounded,
                label: l10n.trafficJamLevels,
                color: YakoColors.olive,
                size: 80,
                onPressed: _toList,
              ),
              if (_solved && !last)
                BigRoundButton(
                  key: const ValueKey('next'),
                  icon: Icons.arrow_forward_rounded,
                  label: l10n.trafficJamNext,
                  color: YakoColors.terracotta,
                  size: 80,
                  onPressed: () => _open(_index! + 1),
                )
              else ...[
                BigRoundButton(
                  key: const ValueKey('undo'),
                  icon: Icons.undo_rounded,
                  label: l10n.trafficJamUndo,
                  size: 80,
                  onPressed: _undo,
                ),
                BigRoundButton(
                  key: const ValueKey('restart'),
                  icon: Icons.replay_rounded,
                  label: l10n.trafficJamRestart,
                  size: 80,
                  onPressed: _restart,
                ),
                BigRoundButton(
                  key: const ValueKey('hint'),
                  icon: Icons.lightbulb_rounded,
                  label: l10n.trafficJamHint,
                  color: const Color(0xFFE0A100),
                  size: 80,
                  onPressed: _hint,
                ),
              ],
            ],
          ),
        ),
        Expanded(
          child: Padding(padding: const EdgeInsets.all(12), child: _board()),
        ),
      ],
    );
  }

  Widget _board() {
    final session = _session!;
    final level = session.level;
    final state = session.state;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return LayoutBuilder(
      builder: (context, box) {
        final side = min(box.maxWidth, box.maxHeight);
        final cell = side / (jamSize + 0.8);
        final pad = cell * 0.4;
        return Center(
          child: SizedBox(
            width: side,
            height: side,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: CustomPaint(painter: _LotPainter(cell, pad)),
                ),
                // The exit, on the end side of the red car's row.
                PositionedDirectional(
                  end: 0,
                  top: pad + jamExitRow * cell,
                  width: pad,
                  height: cell,
                  child: Container(
                    color: const Color(0xFF9E9E9E),
                    child: const FittedBox(
                      child: Icon(
                        Icons.arrow_forward_rounded,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                for (var i = 0; i < level.vehicles.length; i++)
                  _vehicle(i, level.vehicles[i], state[i], cell, pad, rtl),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _vehicle(
    int i,
    JamVehicle v,
    int pos,
    double cell,
    double pad,
    bool rtl,
  ) {
    var along = pos * cell;
    if (_dragging == i) along += _dragPx;
    // The red car drives out through the exit once the puzzle is solved.
    if (_solved && v.isRed) along += cell * 2.2;
    final duration = _dragging == i
        ? Duration.zero
        : _hinting == i
        ? jamHintTime
        : (_solved && v.isRed)
        ? jamExitTime
        : jamSnapTime;
    final across = v.fixed * cell;
    final long = v.length * cell;
    Widget child = _VehicleView(
      picture: _vehiclePicture(i, v),
      horizontal: v.horizontal,
      flip: rtl,
      glow: _hinting == i,
      // Drawn inside the turned, mirrored frame, so always facing right.
      fallback: _VehiclePainter(
        color: v.isRed ? _redCar : _carColors[i % _carColors.length],
        truck: v.isTruck,
      ),
    );
    child = v.horizontal
        ? GestureDetector(
            onTap: () => _services.sounds.play(Sfx.tap),
            onHorizontalDragStart: (_) => _dragStart(i),
            onHorizontalDragUpdate: (d) =>
                _dragUpdate(i, rtl ? -d.delta.dx : d.delta.dx, cell),
            onHorizontalDragEnd: (_) => _dragEnd(i, cell),
            child: child,
          )
        : GestureDetector(
            onTap: () => _services.sounds.play(Sfx.tap),
            onVerticalDragStart: (_) => _dragStart(i),
            onVerticalDragUpdate: (d) => _dragUpdate(i, d.delta.dy, cell),
            onVerticalDragEnd: (_) => _dragEnd(i, cell),
            child: child,
          );
    return AnimatedPositionedDirectional(
      key: ValueKey('vehicle${v.id}'),
      duration: duration,
      curve: Curves.easeInOut,
      start: pad + (v.horizontal ? along : across),
      top: pad + (v.horizontal ? across : along),
      width: v.horizontal ? long : cell,
      height: v.horizontal ? cell : long,
      child: child,
    );
  }
}

/// The puzzle list: numbered buttons, open ones in colour, later ones
/// with a lock.
class _LevelList extends StatelessWidget {
  const _LevelList({
    required this.count,
    required this.unlocked,
    required this.onTap,
  });

  final int count;
  final int unlocked;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return GrowToFit(
      padding: const EdgeInsets.all(16),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 16,
        runSpacing: 16,
        children: [
          for (var i = 0; i < count; i++)
            Semantics(
              button: true,
              label: l10n.trafficJamLevel(i + 1),
              child: ExcludeSemantics(
                child: GestureDetector(
                  key: ValueKey('level$i'),
                  onTap: () => onTap(i),
                  child: Container(
                    width: 96,
                    height: 96,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(28),
                      // Played levels are green, the next one is red like the
                      // car, and the ones to come wait in a soft tone.
                      color: i < unlocked - 1
                          ? YakoColors.olive
                          : i < unlocked
                          ? _redCar
                          : const Color(0x99FFFFFF),
                      border: Border.all(color: Colors.white, width: 4),
                    ),
                    child: Text(
                      formatNumber(i + 1),
                      style: TextStyle(
                        fontFamily: 'Andika',
                        color: i < unlocked
                            ? Colors.white
                            : const Color(0x663D3227),
                        fontSize: 38,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The parking lot: a frame with a 6x6 grid of lane cells.
class _LotPainter extends CustomPainter {
  const _LotPainter(this.cell, this.pad);

  final double cell;
  final double pad;

  @override
  void paint(Canvas canvas, Size size) {
    final frame = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(pad),
    );
    canvas.drawRRect(frame, Paint()..color = const Color(0xFF5D6D7E));
    final lot = Rect.fromLTWH(pad, pad, cell * jamSize, cell * jamSize);
    canvas.drawRect(lot, Paint()..color = const Color(0xFFCFD8DC));
    final line = Paint()
      ..color = const Color(0xFFB0BEC5)
      ..strokeWidth = 2;
    for (var k = 1; k < jamSize; k++) {
      canvas.drawLine(
        Offset(pad + k * cell, pad),
        Offset(pad + k * cell, pad + lot.height),
        line,
      );
      canvas.drawLine(
        Offset(pad, pad + k * cell),
        Offset(pad + lot.width, pad + k * cell),
        line,
      );
    }
  }

  @override
  bool shouldRepaint(_LotPainter oldDelegate) =>
      oldDelegate.cell != cell || oldDelegate.pad != pad;
}

/// Cars two cells long, then buses and trucks three cells long
/// (`assets/pictures/traffic/`). The red car with the star is the child's.
const List<String> _carPictures = [
  'car_blue',
  'car_yellow',
  'car_green',
  'car_orange',
  'car_purple',
];
const List<String> _truckPictures = [
  'truck_oranges',
  'bus_blue',
  'truck_teal',
  'bus_pink',
];

String _vehiclePicture(int i, JamVehicle v) {
  final name = v.isRed
      ? 'car_red'
      : v.isTruck
      ? _truckPictures[i % _truckPictures.length]
      : _carPictures[i % _carPictures.length];
  return 'assets/pictures/traffic/$name.png';
}

/// A car or truck seen from above. The pictures drive to the right: turned
/// to drive down when vertical, mirrored in RTL so they face the exit.
class _VehicleView extends StatelessWidget {
  const _VehicleView({
    required this.picture,
    required this.horizontal,
    required this.flip,
    required this.glow,
    required this.fallback,
  });

  final String picture;
  final bool horizontal;
  final bool flip;
  final bool glow;
  final CustomPainter fallback;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: const Duration(milliseconds: 200),
    padding: const EdgeInsets.all(3),
    decoration: BoxDecoration(
      color: glow ? const Color(0xCCFFF176) : const Color(0x00FFF176),
      borderRadius: BorderRadius.circular(18),
    ),
    child: Transform.flip(
      flipX: horizontal && flip,
      child: RotatedBox(
        quarterTurns: horizontal ? 0 : 1,
        child: Image.asset(
          picture,
          // Fills its squares, so a child can count them: a bus takes three.
          fit: BoxFit.fill,
          filterQuality: FilterQuality.medium,
          excludeFromSemantics: true,
          errorBuilder: (_, _, _) => CustomPaint(painter: fallback),
        ),
      ),
    ),
  );
}

/// The fallback: a car or truck drawn in code, facing right.
class _VehiclePainter extends CustomPainter {
  const _VehiclePainter({required this.color, required this.truck});

  final Color color;
  final bool truck;

  @override
  void paint(Canvas canvas, Size size) {
    // Facing right: length along x, width along y.
    final len = size.width;
    final wid = size.height;
    final m = wid * 0.1;
    final body = RRect.fromRectAndRadius(
      Rect.fromLTWH(m, m, len - 2 * m, wid - 2 * m),
      Radius.circular(wid * 0.22),
    );
    final wheel = Paint()..color = const Color(0xFF263238);
    final ww = wid * 0.28;
    final wh = wid * 0.12;
    for (final x in [len * 0.18, len * 0.82 - ww]) {
      for (final y in [m * 0.4, wid - m * 0.4 - wh]) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, y, ww, wh),
            Radius.circular(wh / 2),
          ),
          wheel,
        );
      }
    }
    canvas.drawRRect(body, Paint()..color = color);
    final glass = Paint()..color = const Color(0xFFE3F2FD);
    final dark = Paint()..color = Colors.black.withValues(alpha: 0.18);
    if (truck) {
      // Cab at the front, a long box behind it.
      final cabStart = len - 2 * m - wid * 0.75;
      canvas.drawRect(
        Rect.fromLTWH(cabStart - m * 0.6, m, m * 0.6, wid - 2 * m),
        dark,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            len - m - wid * 0.35,
            wid * 0.24,
            wid * 0.18,
            wid * 0.52,
          ),
          Radius.circular(wid * 0.05),
        ),
        glass,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(m * 2, wid * 0.28, cabStart - m * 3.5, wid * 0.44),
          Radius.circular(wid * 0.06),
        ),
        Paint()..color = Colors.white.withValues(alpha: 0.25),
      );
    } else {
      // Windscreen at the front, back window behind the roof.
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(len * 0.58, wid * 0.22, len * 0.14, wid * 0.56),
          Radius.circular(wid * 0.06),
        ),
        glass,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(len * 0.26, wid * 0.24, len * 0.1, wid * 0.52),
          Radius.circular(wid * 0.06),
        ),
        glass,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(len * 0.36, wid * 0.24, len * 0.22, wid * 0.52),
          Radius.circular(wid * 0.06),
        ),
        dark,
      );
    }
    // Headlights at the front.
    final light = Paint()..color = const Color(0xFFFFF59D);
    canvas.drawCircle(Offset(len - m * 1.8, wid * 0.24), wid * 0.06, light);
    canvas.drawCircle(Offset(len - m * 1.8, wid * 0.76), wid * 0.06, light);
  }

  @override
  bool shouldRepaint(_VehiclePainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.truck != truck;
}
