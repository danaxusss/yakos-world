import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../app/app_services.dart';
import '../../audio/sounds.dart';
import '../../audio/voice.dart';
import '../../characters/friends.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../rewards/celebration.dart';
import '../../widgets/friend_game_bar.dart';
import '../../widgets/picture_art.dart';
import '../../widgets/shape_symbol.dart';
import 'spot_difference.dart';
import '../../widgets/game_frame.dart';

/// How long a finished round stays in view before the next one.
const Duration spotRoundPause = Duration(milliseconds: 2000);

/// Colour-blind friendly palette (Okabe–Ito) for painted shapes.
const List<Color> spotPalette = [
  Color(0xFFD55E00),
  Color(0xFF0072B2),
  Color(0xFFF0E442),
  Color(0xFF009E73),
  Color(0xFFE69F00),
  Color(0xFFCC79A7),
];

const Color _ringColor = Color(0xFFE8743B);

/// "Spot the difference": two grids side by side (stacked on a tall
/// screen) that differ in a few cells. Tap a difference in either grid to
/// circle it in both; any other cell wobbles softly. Rounds are generated,
/// so they never run out.
class SpotDifferenceScreen extends StatefulWidget {
  const SpotDifferenceScreen({super.key, this.random, this.rounds = 3});

  final Random? random;
  final int rounds;

  @override
  State<SpotDifferenceScreen> createState() => _SpotDifferenceScreenState();
}

class _SpotDifferenceScreenState extends State<SpotDifferenceScreen> {
  SpotSession? _session;
  String _sessionId = '';
  FriendReaction _reaction = FriendReaction.hello;
  bool _celebrating = false;
  Timer? _next;
  int _missCell = -1;
  int _missCount = 0;

  AppServices get _services => AppServices.of(context);
  String get _lang => Localizations.localeOf(context).languageCode;
  int? get _profileId => _services.settings.activeProfile?.id;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_session == null) _start();
  }

  @override
  void dispose() {
    _next?.cancel();
    super.dispose();
  }

  void _start() {
    _next?.cancel();
    _sessionId = DateTime.now().microsecondsSinceEpoch.toString();
    _session = SpotSession(
      band: _services.settings.ageBand,
      totalRounds: widget.rounds,
      random: widget.random,
    );
    _celebrating = false;
    _reaction = _reaction.next(YakoMotion.wave);
    _ask();
  }

  void _say(String text, String key) => _services.voice.say(
    Utterance(text, clips: ['assets/audio/$_lang/ui/$key.mp3']),
    language: _lang,
  );

  void _ask() {
    if (_session == null || _celebrating) return;
    final l10n = AppLocalizations.of(context);
    _say(l10n.spotDiffInstruction, 'spotDiffInstruction');
  }

  void _record(bool correct) => unawaited(
    _services.db.recordAttempt(
      profileId: _profileId,
      skillId: 'logic.spot_difference',
      sessionId: _sessionId,
      correct: correct,
    ),
  );

  void _tap(int cell) {
    final l10n = AppLocalizations.of(context);
    switch (_session!.tap(cell)) {
      case SpotTap.ignored:
        _services.sounds.play(Sfx.tap);
      case SpotTap.miss:
        _services.sounds.play(Sfx.tap);
        setState(() {
          _missCell = cell;
          _missCount++;
        });
      case SpotTap.found:
        _record(true);
        _services.sounds.play(Sfx.correct);
        _say(l10n.spotDiffFound, 'spotDiffFound');
        setState(() => _reaction = _reaction.next(YakoMotion.giggle));
      case SpotTap.roundDone:
        _record(true);
        _services.sounds.play(Sfx.correct);
        _say(l10n.spotDiffAllFound, 'spotDiffAllFound');
        setState(() => _reaction = _reaction.next(YakoMotion.celebrate));
        _next = Timer(spotRoundPause, _advance);
    }
  }

  void _advance() {
    if (!mounted) return;
    final session = _session!;
    if (session.isFinished) {
      final l10n = AppLocalizations.of(context);
      _say(l10n.celebration, 'celebration');
      unawaited(celebrateFinish(context));
      setState(() {
        _celebrating = true;
        _reaction = _reaction.next(YakoMotion.celebrate);
      });
      return;
    }
    setState(() {
      session.next();
      _missCell = -1;
      _reaction = _reaction.next(YakoMotion.idle);
    });
  }

  @override
  Widget build(BuildContext context) {
    final session = _session!;
    final l10n = AppLocalizations.of(context);
    final Widget body;
    if (_celebrating) {
      body = PlayAgainButton(onPressed: () => setState(_start));
    } else {
      final round = session.round;
      Widget grid(String prefix, List<SpotItem?> items, String label) => _Grid(
        keyPrefix: prefix,
        label: label,
        columns: round.columns,
        items: items,
        found: session.found,
        missCell: _missCell,
        missCount: _missCount,
        onTap: _tap,
      );
      final a = grid('a', round.first, l10n.spotDiffFirstGrid);
      final b = grid('b', round.second, l10n.spotDiffSecondGrid);
      body = Padding(
        padding: const EdgeInsets.all(12),
        child: LayoutBuilder(
          builder: (context, box) {
            final wide = box.maxWidth >= box.maxHeight;
            final children = [
              Expanded(child: Center(child: a)),
              const SizedBox.square(dimension: 16),
              Expanded(child: Center(child: b)),
            ];
            return wide ? Row(children: children) : Column(children: children);
          },
        ),
      );
    }
    return Scaffold(
      backgroundColor: const Color(0xFFEFF6E8),
      body: SafeArea(
        child: GameFrame.friend(
          friendBar: FriendGameBar(
            friend: Friend.qonfod,
            reaction: _reaction,
            friendHeight: 100,
            onRepeat: _celebrating ? null : _ask,
          ),
          children: [
            if (!_celebrating)
              _FoundDots(
                total: session.round.changes.length,
                found: session.found.length,
              ),
            Expanded(child: body),
            RoundStars(
              total: session.totalRounds,
              earned: session.finishedRounds,
            ),
          ],
        ),
      ),
    );
  }
}

/// One empty ring per difference; a found one fills in.
class _FoundDots extends StatelessWidget {
  const _FoundDots({required this.total, required this.found});

  final int total;
  final int found;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < total; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            width: 22,
            height: 22,
            margin: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: i < found ? _ringColor : Colors.white,
              border: Border.all(color: _ringColor, width: 3),
            ),
          ),
      ],
    ),
  );
}

/// A grid of cells. Cell 0 sits on the start side, so it mirrors in RTL;
/// both grids mirror the same way.
class _Grid extends StatelessWidget {
  const _Grid({
    required this.keyPrefix,
    required this.label,
    required this.columns,
    required this.items,
    required this.found,
    required this.missCell,
    required this.missCount,
    required this.onTap,
  });

  final String keyPrefix;
  final String label;
  final int columns;
  final List<SpotItem?> items;
  final Set<int> found;
  final int missCell;
  final int missCount;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final cellLabel = AppLocalizations.of(context).spotDiffCell;
    final rows = items.length ~/ columns;
    return Semantics(
      container: true,
      label: label,
      child: AspectRatio(
        aspectRatio: columns / rows,
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0x33000000), width: 2),
          ),
          child: Column(
            children: [
              for (var r = 0; r < rows; r++)
                Expanded(
                  child: Row(
                    children: [
                      for (var c = 0; c < columns; c++)
                        Expanded(child: _cell(r * columns + c, cellLabel)),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cell(int i, String cellLabel) {
    final item = items[i];
    final Widget art;
    if (item == null) {
      art = const SizedBox.expand();
    } else if (item.picture case final picture?) {
      art = LayoutBuilder(
        builder: (context, box) => PictureArt(
          picturePath('memory', picture),
          size: min(box.maxWidth, box.maxHeight),
        ),
      );
    } else {
      art = ShapeSymbol(shape: item.shape!, color: spotPalette[item.colour]);
    }
    return Semantics(
      button: true,
      label: cellLabel,
      child: GestureDetector(
        key: ValueKey('$keyPrefix$i'),
        behavior: HitTestBehavior.opaque,
        onTap: () => onTap(i),
        child: Wobble(
          trigger: missCell == i ? missCount : 0,
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Padding(padding: const EdgeInsets.all(4), child: art),
                AnimatedOpacity(
                  opacity: found.contains(i) ? 1 : 0,
                  duration: const Duration(milliseconds: 250),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: _ringColor, width: 5),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
