import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../app/app_services.dart';
import '../../app/theme.dart';
import '../../audio/voice.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../widgets/answer_feedback.dart';
import '../../widgets/big_round_button.dart';
import '../../widgets/yako_image.dart';
import 'drag_match.dart';
import '../../rewards/celebration.dart';

/// Letter match: drag each letter onto its partner (capital to small letter
/// in English and French; isolated to initial form in Arabic). Ages 2–3 tap
/// instead of dragging, and the letter flies home by itself.
///
/// The same screen plays other match packs in `assets/content/<folder>/`,
/// e.g. Tifinagh letters matched to the letters of the app's language.
class LetterMatchScreen extends StatefulWidget {
  const LetterMatchScreen({
    super.key,
    this.folder = 'letter_match',
    this.instructionKey,
    this.instruction,
    this.random,
  }) : assert((instruction == null) == (instructionKey == null));

  /// Content folder of the pack; its recordings are in
  /// `assets/audio/<language>/<folder>/`.
  final String folder;

  /// Drag instruction and the ARB key of its voice clip, for packs that are
  /// not big and small letters. Ages 2–3 always hear the tap instruction.
  final String? instructionKey;
  final String Function(AppLocalizations l10n)? instruction;

  final Random? random;

  @override
  State<LetterMatchScreen> createState() => _LetterMatchScreenState();
}

class _LetterMatchScreenState extends State<LetterMatchScreen> {
  MatchPack? _pack;
  MatchSession? _session;
  String? _language;
  String _sessionId = '';

  /// Boards played so far: Arabic takes the letter forms in turn.
  int _boards = 0;
  String? _form;
  MatchPair? _selected;

  /// Goes up on each wrong drop, per target, to wobble it.
  final Map<String, int> _wobbles = {};
  YakoPose _yako = YakoPose.listening;

  AppServices get _services => AppServices.of(context);
  bool get _tapOnly => _services.settings.ageBand.errorless;
  int? get _profileId => _services.settings.activeProfile?.id;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final language = Localizations.localeOf(context).languageCode;
    if (language == _language) return;
    _language = language;
    MatchPack.load(widget.folder, language).then((pack) {
      if (!mounted) return;
      _pack = pack;
      _start();
    });
  }

  void _start() {
    setState(() {
      _sessionId = DateTime.now().microsecondsSinceEpoch.toString();
      final forms = _pack!.forms;
      _form = forms.isEmpty ? null : forms[_boards % forms.length];
      _boards++;
      _session = MatchSession(
        pairs: _pack!.pairs,
        count: matchPairsFor(_services.settings.ageBand),
        form: _form,
        random: widget.random,
      );
      _selected = null;
      _wobbles.clear();
      _yako = YakoPose.listening;
    });
    _instruct();
  }

  void _say(String text, List<String> clips) =>
      _services.voice.say(Utterance(text, clips: clips), language: _language!);

  String _ui(String key) => 'assets/audio/$_language/ui/$key.mp3';

  void _instruct() {
    final l10n = AppLocalizations.of(context);
    if (_tapOnly) {
      _say(l10n.letterMatchTapInstruction, [_ui('letterMatchTapInstruction')]);
    } else if (widget.instruction case final instruction?) {
      _say(instruction(l10n), [_ui(widget.instructionKey!)]);
    } else {
      final (text, key) = switch (_form) {
        'medial' => (
          l10n.letterMatchMedialInstruction,
          'letterMatchMedialInstruction',
        ),
        'final' => (
          l10n.letterMatchFinalInstruction,
          'letterMatchFinalInstruction',
        ),
        _ => (l10n.letterMatchInstruction, 'letterMatchInstruction'),
      };
      _say(text, [_ui(key)]);
    }
  }

  void _drop(MatchPair source, MatchPair target) {
    final session = _session!;
    final l10n = AppLocalizations.of(context);
    final clip = 'assets/audio/$_language/${widget.folder}/${source.clip}.mp3';
    switch (session.drop(source, target)) {
      case DropOutcome.matched:
        unawaited(
          _services.db.recordAttempt(
            profileId: _profileId,
            skillId: _pack!.skillId(source),
            sessionId: _sessionId,
            correct: session.firstTry(source),
          ),
        );
        if (session.isFinished) {
          _say('${source.say}! ${l10n.celebration}', [
            clip,
            _ui('celebration'),
          ]);
          unawaited(celebrateFinish(context));
          _yako = YakoPose.jumping;
        } else {
          _say('${source.say}! ${l10n.praiseWellDone}', [
            clip,
            _ui('praiseWellDone'),
          ]);
          _yako = YakoPose.laughing;
        }
      case DropOutcome.notThisOne:
        // The letter floats back; Yako names it so the child can try again.
        _say(source.say, [clip]);
        _yako = YakoPose.thinking;
        _wobbles[target.id] = (_wobbles[target.id] ?? 0) + 1;
      case DropOutcome.ignored:
        break;
    }
    setState(() => _selected = null);
  }

  void _tapSource(MatchPair source) {
    if (_session!.matched.contains(source.id)) return;
    if (_tapOnly) {
      // Toddlers: the letter goes home by itself.
      _drop(source, source);
      return;
    }
    _say(source.say, [
      'assets/audio/$_language/${widget.folder}/${source.clip}.mp3',
    ]);
    setState(() => _selected = _selected?.id == source.id ? null : source);
  }

  void _tapTarget(MatchPair target) {
    final selected = _selected;
    if (selected != null) _drop(selected, target);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final session = _session;
    return Scaffold(
      body: SafeArea(
        child: session == null
            // Content loads from the app bundle in a blink: no spinner.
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
                          child: Center(child: YakoImage(_yako, height: 120)),
                        ),
                        BigRoundButton(
                          icon: session.isFinished
                              ? Icons.replay_rounded
                              : Icons.volume_up_rounded,
                          label: session.isFinished
                              ? l10n.playAgainButton
                              : l10n.repeatButton,
                          color: YakoColors.terracotta,
                          onPressed: session.isFinished ? _start : _instruct,
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, c) {
                        final n = session.sources.length;
                        final size = min(
                          c.maxWidth / n - 24,
                          c.maxHeight / 2 - 48,
                        ).clamp(minTouchTarget + 24, 180.0);
                        return Column(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                for (final s in session.sources)
                                  _Source(
                                    pair: s,
                                    size: size,
                                    done: session.matched.contains(s.id),
                                    selected: _selected?.id == s.id,
                                    draggable: !_tapOnly,
                                    onTap: () => _tapSource(s),
                                  ),
                              ],
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                for (final t in session.targets)
                                  _Target(
                                    pair: t,
                                    size: size,
                                    done: session.matched.contains(t.id),
                                    wobbles: _wobbles[t.id] ?? 0,
                                    onDrop: (s) => _drop(s, t),
                                    onTap: () => _tapTarget(t),
                                  ),
                              ],
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _LetterCard extends StatelessWidget {
  const _LetterCard({
    required this.text,
    required this.size,
    required this.color,
    this.textColor = Colors.white,
    this.border,
  });

  final String text;
  final double size;
  final Color color;
  final Color textColor;
  final Color? border;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: border ?? Colors.white, width: 6),
        boxShadow: const [BoxShadow(blurRadius: 6, color: Color(0x33000000))],
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: size * 0.5,
          fontWeight: FontWeight.w700,
          color: textColor,
          height: 1.2,
        ),
      ),
    );
  }
}

class _Source extends StatelessWidget {
  const _Source({
    required this.pair,
    required this.size,
    required this.done,
    required this.selected,
    required this.draggable,
    required this.onTap,
  });

  final MatchPair pair;
  final double size;
  final bool done;
  final bool selected;
  final bool draggable;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    if (done) return SizedBox.square(dimension: size);
    final card = _LetterCard(
      text: pair.from,
      size: size,
      color: YakoColors.sea,
      border: selected ? const Color(0xFFD9A441) : null,
    );
    // A picked-up letter lifts, so the child sees what is in hand.
    final lifted = AnimatedScale(
      scale: selected ? 1.12 : 1,
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOutBack,
      child: card,
    );
    final tappable = Semantics(
      button: true,
      label: pair.from,
      child: GestureDetector(onTap: onTap, child: lifted),
    );
    if (!draggable) return tappable;
    return Draggable<MatchPair>(
      data: pair,
      feedback: Material(
        color: Colors.transparent,
        child: Transform.scale(scale: 1.1, child: card),
      ),
      childWhenDragging: Opacity(opacity: 0.3, child: card),
      child: tappable,
    );
  }
}

class _Target extends StatelessWidget {
  const _Target({
    required this.pair,
    required this.size,
    required this.done,
    required this.wobbles,
    required this.onDrop,
    required this.onTap,
  });

  final MatchPair pair;
  final double size;
  final bool done;
  final int wobbles;
  final void Function(MatchPair source) onDrop;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return DragTarget<MatchPair>(
      onWillAcceptWithDetails: (_) => !done,
      onAcceptWithDetails: (details) => onDrop(details.data),
      builder: (context, candidates, _) {
        final hovering = candidates.isNotEmpty;
        return Semantics(
          button: true,
          label: pair.to,
          child: GestureDetector(
            onTap: onTap,
            child: AnswerFeedback(
              correct: done,
              wrongs: wobbles,
              tickSize: max(32, size * 0.3),
              child: AnimatedScale(
                scale: hovering ? 1.08 : 1,
                duration: const Duration(milliseconds: 150),
                child: _LetterCard(
                  text: pair.to,
                  size: size,
                  color: done
                      ? const Color(0xFFD9A441)
                      : (hovering ? const Color(0xFFFFF4DC) : Colors.white),
                  textColor: done ? Colors.white : YakoColors.ink,
                  border: done ? Colors.white : YakoColors.sea,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
