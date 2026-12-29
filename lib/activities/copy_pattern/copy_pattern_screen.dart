import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../app/app_services.dart';
import '../../app/theme.dart';
import '../../audio/sounds.dart';
import '../../audio/voice.dart';
import '../../characters/friends.dart';
import '../../content/colors_pack.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../rewards/celebration.dart';
import '../../widgets/picture_art.dart';
import '../../widgets/big_round_button.dart';
import '../../widgets/friend_game_bar.dart';
import 'copy_pattern.dart';
import '../../widgets/game_frame.dart';

/// How long the train stays in view before it drives into the tunnel.
const Duration trainLookTime = Duration(milliseconds: 3500);

/// Screen of the copy-a-pattern template on Logic Forest: "Copy the
/// pattern" (model beside the grid) and "Train from memory" (the model
/// hides; "look again" brings it back).
class CopyPatternScreen extends StatefulWidget {
  const CopyPatternScreen({
    super.key,
    required this.mode,
    this.random,
    this.rounds = 5,
  });

  final PatternMode mode;
  final Random? random;
  final int rounds;

  @override
  State<CopyPatternScreen> createState() => _CopyPatternScreenState();
}

class _CopyPatternScreenState extends State<CopyPatternScreen> {
  ColorsPack? _colors;
  CopyPatternSession? _session;
  String _sessionId = '';
  FriendReaction _reaction = FriendReaction.hello;
  bool _celebrating = false;
  bool _looking = false;
  int _wobble = 0;
  Timer? _next;
  Timer? _look;

  bool get _train => widget.mode == PatternMode.train;
  AppServices get _services => AppServices.of(context);
  String get _lang => Localizations.localeOf(context).languageCode;
  int? get _profileId => _services.settings.activeProfile?.id;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_colors != null) return;
    ColorsPack.load().then((pack) {
      if (!mounted) return;
      _colors = pack;
      _start();
    });
  }

  @override
  void dispose() {
    _next?.cancel();
    _look?.cancel();
    super.dispose();
  }

  void _start() {
    setState(() {
      _sessionId = DateTime.now().microsecondsSinceEpoch.toString();
      _session = CopyPatternSession(
        mode: widget.mode,
        band: _services.settings.ageBand,
        totalRounds: widget.rounds,
        random: widget.random,
      );
      _celebrating = false;
      _reaction = _reaction.next(YakoMotion.wave);
    });
    _beginRound();
  }

  void _say(String text, List<String> clips) =>
      _services.voice.say(Utterance(text, clips: clips), language: _lang);

  String _ui(String key) => 'assets/audio/$_lang/ui/$key.mp3';

  ColorItem _color(String id) => _colors!.items.firstWhere((c) => c.id == id);

  void _beginRound() {
    if (_train) {
      _showTrain();
    } else {
      _ask();
    }
  }

  /// Shows the train, then sends it into the tunnel.
  void _showTrain() {
    final l10n = AppLocalizations.of(context);
    _look?.cancel();
    setState(() => _looking = true);
    _say(l10n.copyTrainLook, [_ui('copyTrainLook')]);
    _look = Timer(trainLookTime, () {
      if (!mounted) return;
      _services.sounds.play(Sfx.whoosh);
      setState(() => _looking = false);
      _ask();
    });
  }

  void _ask() {
    if (_session == null || _celebrating) return;
    final l10n = AppLocalizations.of(context);
    if (_train) {
      _say(l10n.copyTrainInstruction, [_ui('copyTrainInstruction')]);
    } else {
      _say(l10n.copyPatternInstruction, [_ui('copyPatternInstruction')]);
    }
  }

  void _pick(String color) {
    final session = _session!;
    if (session.isSolved) return;
    _services.sounds.play(Sfx.tap);
    final item = _color(color);
    _say(item.word(_lang), [_colors!.wordClip(_lang, item)]);
    setState(() => session.select(color));
  }

  void _paint(int cell) {
    final session = _session!;
    if (_looking) return;
    final l10n = AppLocalizations.of(context);
    switch (session.paint(cell)) {
      case PaintOutcome.painted:
        _services.sounds.play(Sfx.tap);
        setState(() => _reaction = _reaction.next(YakoMotion.giggle));
      case PaintOutcome.tryAgain:
        _services.sounds.play(Sfx.tryAgain);
        _say(l10n.copyPatternAlmost, [_ui('copyPatternAlmost')]);
        setState(() {
          _wobble++;
          _reaction = _reaction.next(YakoMotion.encourage);
        });
      case PaintOutcome.solved:
        _solved();
      case PaintOutcome.ignored:
        break;
    }
  }

  void _solved() {
    final session = _session!;
    final l10n = AppLocalizations.of(context);
    _services.sounds.play(Sfx.correct);
    unawaited(
      _services.db.recordAttempt(
        profileId: _profileId,
        skillId: 'logic.${_train ? 'train' : 'mosaic'}.${session.cellCount}',
        sessionId: _sessionId,
        correct: session.firstTry,
      ),
    );
    _say(l10n.praiseGreat, [_ui('praiseGreat')]);
    setState(() => _reaction = _reaction.next(YakoMotion.celebrate));
    _next = Timer(const Duration(milliseconds: 2200), _advance);
  }

  void _advance() {
    if (!mounted) return;
    final session = _session!;
    if (session.isFinished) {
      final l10n = AppLocalizations.of(context);
      _say(l10n.celebration, [_ui('celebration')]);
      unawaited(celebrateFinish(context));
      setState(() {
        _celebrating = true;
        _reaction = _reaction.next(YakoMotion.celebrate);
      });
      return;
    }
    session.next();
    setState(() => _reaction = _reaction.next(YakoMotion.idle));
    _beginRound();
  }

  @override
  Widget build(BuildContext context) {
    final session = _session;
    final l10n = AppLocalizations.of(context);
    final Widget body;
    if (session == null) {
      body = const Expanded(child: SizedBox());
    } else if (_celebrating) {
      body = Expanded(
        child: PlayAgainButton(onPressed: () => setState(_start)),
      );
    } else {
      body = Expanded(
        child: Column(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _train ? _trainBoard(session, l10n) : _mosaic(session),
              ),
            ),
            _Palette(
              colors: [for (final id in session.palette) _color(id)],
              selected: session.selected,
              language: _lang,
              onPick: _pick,
            ),
          ],
        ),
      );
    }
    return Scaffold(
      backgroundColor: const Color(0xFFEFF3E0),
      body: SafeArea(
        child: GameFrame.friend(
          friendBar: FriendGameBar(
            friend: Friend.qonfod,
            reaction: _reaction,
            friendHeight: 100,
            onRepeat: _celebrating ? null : _ask,
          ),
          children: [
            body,
            if (session != null)
              RoundStars(
                total: session.totalRounds,
                earned: session.finishedRounds,
              ),
          ],
        ),
      ),
    );
  }

  Widget _mosaic(CopyPatternSession session) => Row(
    children: [
      Expanded(
        child: _Grid(
          session: session,
          cells: [for (final c in session.model) _color(c).color],
          label: AppLocalizations.of(context).copyPatternModel,
        ),
      ),
      Icon(
        Directionality.of(context) == TextDirection.rtl
            ? Icons.arrow_back_rounded
            : Icons.arrow_forward_rounded,
        size: 48,
        color: YakoColors.olive,
      ),
      Expanded(
        child: _Grid(
          key: ValueKey('copy${session.roundIndex}'),
          session: session,
          cells: [
            for (final c in session.copy) c == null ? null : _color(c).color,
          ],
          wrong: session.wrongCells,
          wobble: _wobble,
          onTap: _paint,
          label: AppLocalizations.of(context).copyPatternInstruction,
        ),
      ),
    ],
  );

  Widget _trainBoard(CopyPatternSession session, AppLocalizations l10n) =>
      Column(
        children: [
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 400),
              child: _looking
                  ? _Train(
                      key: const ValueKey('model'),
                      cells: session.model,
                      label: l10n.copyPatternModel,
                    )
                  : Center(
                      key: const ValueKey('tunnel'),
                      child: BigRoundButton(
                        icon: Icons.visibility_rounded,
                        label: l10n.copyTrainLookAgain,
                        color: YakoColors.olive,
                        onPressed: session.isSolved ? () {} : _showTrain,
                      ),
                    ),
            ),
          ),
          Expanded(
            child: _Train(
              key: ValueKey('copy${session.roundIndex}'),
              cells: session.copy,
              wrong: session.wrongCells,
              wobble: _wobble,
              onTap: _looking ? null : _paint,
              label: l10n.copyTrainInstruction,
            ),
          ),
        ],
      );
}

/// A picture of the train (`assets/pictures/train/`): the engine faces left.
String trainPicture(String name) => picturePath('train', name);

/// An empty or filled cell: a dashed-looking pale square until painted.
Widget _cell(Color? color, {bool wrong = false}) => AnimatedContainer(
  duration: const Duration(milliseconds: 200),
  decoration: BoxDecoration(
    color: color ?? Colors.white,
    borderRadius: BorderRadius.circular(12),
    border: Border.all(
      color: wrong ? const Color(0xFFE08A2E) : const Color(0x33000000),
      width: wrong ? 4 : 2,
    ),
  ),
);

/// The model or the copy of a mosaic: a square grid of cells.
class _Grid extends StatelessWidget {
  const _Grid({
    super.key,
    required this.session,
    required this.cells,
    required this.label,
    this.wrong = const {},
    this.wobble = 0,
    this.onTap,
  });

  final CopyPatternSession session;
  final List<Color?> cells;
  final String label;
  final Set<int> wrong;
  final int wobble;
  final ValueChanged<int>? onTap;

  @override
  Widget build(BuildContext context) => Center(
    child: AspectRatio(
      aspectRatio: session.columns / session.rows,
      child: Semantics(
        label: label,
        container: true,
        child: _Wobble(
          wobble: wobble,
          child: GridView.count(
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: session.columns,
            mainAxisSpacing: 6,
            crossAxisSpacing: 6,
            padding: const EdgeInsets.all(8),
            children: [
              for (var i = 0; i < cells.length; i++)
                GestureDetector(
                  key: onTap == null ? null : ValueKey('cell$i'),
                  onTap: onTap == null ? null : () => onTap!(i),
                  child: _cell(cells[i], wrong: wrong.contains(i)),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// A train: the engine at the front (start side), then one wagon per cell,
/// each in the picture of its colour (white until painted).
class _Train extends StatelessWidget {
  const _Train({
    super.key,
    required this.cells,
    required this.label,
    this.wrong = const {},
    this.wobble = 0,
    this.onTap,
  });

  /// Colour ids, null for a wagon that is not painted yet.
  final List<String?> cells;
  final String label;
  final Set<int> wrong;
  final int wobble;
  final ValueChanged<int>? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    container: true,
    child: _Wobble(
      wobble: wobble,
      child: LayoutBuilder(
        builder: (context, c) {
          final size = min(
            min(c.maxHeight * 0.8, 130.0),
            (c.maxWidth - 16) / (cells.length + 1.3) - 8,
          );
          return Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Transform.flip(
                  flipX: Directionality.of(context) == TextDirection.rtl,
                  child: PictureArt(
                    trainPicture('engine'),
                    size: size * 1.2,
                    fallback: Icons.train_rounded,
                  ),
                ),
                for (var i = 0; i < cells.length; i++)
                  Padding(
                    padding: const EdgeInsets.all(4),
                    child: GestureDetector(
                      key: onTap == null ? null : ValueKey('cell$i'),
                      onTap: onTap == null ? null : () => onTap!(i),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: size,
                        height: size,
                        decoration: BoxDecoration(
                          color: wrong.contains(i)
                              ? const Color(0x55E08A2E)
                              : const Color(0x00E08A2E),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: PictureArt(
                          trainPicture('wagon_${cells[i] ?? 'white'}'),
                          size: size,
                          fallback: Icons.directions_railway_rounded,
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

/// The paint pots. The chosen one is bigger and ringed.
class _Palette extends StatelessWidget {
  const _Palette({
    required this.colors,
    required this.selected,
    required this.language,
    required this.onPick,
  });

  final List<ColorItem> colors;
  final String? selected;
  final String language;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Wrap(
      alignment: WrapAlignment.center,
      spacing: 14,
      children: [
        for (final c in colors)
          Semantics(
            button: true,
            selected: c.id == selected,
            label: c.word(language),
            child: GestureDetector(
              onTap: () => onPick(c.id),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                // At least the 72 px touch target.
                width: c.id == selected ? 88 : 76,
                height: c.id == selected ? 88 : 76,
                decoration: BoxDecoration(
                  color: c.color,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: c.id == selected ? Colors.white : Colors.transparent,
                    width: 6,
                  ),
                  boxShadow: const [
                    BoxShadow(blurRadius: 6, color: Color(0x44000000)),
                  ],
                ),
                child: c.id == selected
                    ? const Icon(Icons.brush_rounded, color: Colors.white)
                    : null,
              ),
            ),
          ),
      ],
    ),
  );
}

/// Shakes its child gently each time [wobble] changes.
class _Wobble extends StatefulWidget {
  const _Wobble({required this.wobble, required this.child});

  final int wobble;
  final Widget child;

  @override
  State<_Wobble> createState() => _WobbleState();
}

class _WobbleState extends State<_Wobble> with SingleTickerProviderStateMixin {
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 400),
  );

  @override
  void didUpdateWidget(_Wobble old) {
    super.didUpdateWidget(old);
    if (widget.wobble != old.wobble) _shake.forward(from: 0);
  }

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _shake,
    builder: (context, child) => Transform.translate(
      offset: Offset(sin(_shake.value * pi * 6) * 8 * (1 - _shake.value), 0),
      child: child,
    ),
    child: widget.child,
  );
}
