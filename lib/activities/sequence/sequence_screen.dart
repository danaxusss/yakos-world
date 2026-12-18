import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../app/app_services.dart';
import '../../app/theme.dart';
import '../../audio/voice.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../widgets/big_round_button.dart';
import '../../widgets/picture_art.dart';
import '../../widgets/yako_image.dart';
import 'sequence_pack.dart';
import 'sequence_session.dart';
import '../../rewards/celebration.dart';

/// "Put the steps in order": places along the top, shuffled cards below. The
/// child taps the card that comes next. Reused for any [SequencePack].
class SequenceScreen extends StatefulWidget {
  const SequenceScreen({
    super.key,
    required this.assetPath,
    required this.instructionKey,
    required this.instruction,
    required this.pictures,
    this.icons = const {},
    this.scene,
    this.color = YakoColors.sea,
    this.pack,
    this.random,
  });

  final String assetPath;

  /// ARB key of the spoken instruction; its clip is `ui/<key>.mp3`.
  final String instructionKey;
  final String Function(AppLocalizations l10n) instruction;

  /// Picture key of a step to its picture asset.
  final Map<String, String> pictures;

  /// Picture key of a step to the icon shown until its picture exists.
  final Map<String, IconData> icons;

  /// A picture of the whole routine, shown beside Yako so the child sees
  /// what the steps are for. Tapping it says the instruction again.
  final String? scene;
  final Color color;

  /// Injected in tests; loaded from [assetPath] otherwise.
  final SequencePack? pack;
  final Random? random;

  @override
  State<SequenceScreen> createState() => _SequenceScreenState();
}

class _SequenceScreenState extends State<SequenceScreen> {
  SequencePack? _pack;
  SequenceSession? _session;
  YakoPose _yako = YakoPose.listening;
  int? _wobble;
  bool _showHint = false;
  Timer? _wobbleTimer;

  AppServices get _services => AppServices.of(context);
  String get _lang => Localizations.localeOf(context).languageCode;

  @override
  void initState() {
    super.initState();
    final pack = widget.pack;
    if (pack != null) {
      _pack = pack;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _start();
      });
    } else {
      SequencePack.load(widget.assetPath).then((p) {
        if (!mounted) return;
        _pack = p;
        _start();
      });
    }
  }

  @override
  void dispose() {
    _wobbleTimer?.cancel();
    super.dispose();
  }

  void _say(String text, List<String> clips) =>
      _services.voice.say(Utterance(text, clips: clips), language: _lang);

  String _ui(String key) => 'assets/audio/$_lang/ui/$key.mp3';

  void _start() {
    final pack = _pack!;
    final band = _services.settings.ageBand;
    setState(() {
      _session = SequenceSession(
        pack: pack,
        prefilled: prefilledFor(band, pack.steps.length),
        errorless: band.errorless,
        random: widget.random,
      );
      _yako = YakoPose.listening;
      _showHint = false;
    });
    _sayInstruction();
  }

  void _sayInstruction() {
    final l10n = AppLocalizations.of(context);
    _say(widget.instruction(l10n), [_ui(widget.instructionKey)]);
  }

  void _tap(int stepIndex) {
    final session = _session!;
    final l10n = AppLocalizations.of(context);
    final step = session.pack.steps[stepIndex];
    final word = step.word(_lang);
    final clip = session.pack.stepClip(_lang, step);
    final outcome = session.tap(stepIndex);
    switch (outcome) {
      case PlaceOutcome.placed:
        _say(word, [clip]);
        _yako = YakoPose.happy;
        _showHint = false;
      case PlaceOutcome.finished:
        _say('$word. ${l10n.celebration}', [clip, _ui('celebration')]);
        unawaited(celebrateFinish(context));
        _yako = YakoPose.jumping;
        _showHint = false;
      case PlaceOutcome.tryAgain:
        _say(l10n.sequenceWhatNext, [_ui('sequenceWhatNext')]);
        _yako = YakoPose.thinking;
        _wobbleCard(stepIndex);
        _showHint = session.wrongTaps >= 2;
      case PlaceOutcome.shown:
        _say(word, [clip]);
        _yako = YakoPose.listening;
        _showHint = true;
      case PlaceOutcome.ignored:
        return;
    }
    setState(() {});
  }

  void _wobbleCard(int stepIndex) {
    _wobbleTimer?.cancel();
    _wobble = stepIndex;
    _wobbleTimer = Timer(const Duration(milliseconds: 500), () {
      if (mounted) setState(() => _wobble = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final session = _session;
    return Scaffold(
      backgroundColor: Color.lerp(YakoColors.sand, widget.color, 0.1),
      body: SafeArea(
        child: session == null
            ? const Center(child: CircularProgressIndicator())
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
                          child: Center(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (widget.scene case final scene?) ...[
                                  GestureDetector(
                                    onTap: _sayInstruction,
                                    child: ClipRRect(
                                      key: const ValueKey('sequenceScene'),
                                      borderRadius: BorderRadius.circular(20),
                                      child: PictureArt(scene, size: 120),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                ],
                                Flexible(child: YakoImage(_yako, height: 120)),
                              ],
                            ),
                          ),
                        ),
                        BigRoundButton(
                          icon: session.isFinished
                              ? Icons.replay_rounded
                              : Icons.volume_up_rounded,
                          label: session.isFinished
                              ? l10n.playAgainButton
                              : l10n.repeatButton,
                          color: YakoColors.terracotta,
                          onPressed: session.isFinished
                              ? _start
                              : _sayInstruction,
                        ),
                      ],
                    ),
                  ),
                  // The places, in reading order (right to left in Arabic).
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (var i = 0; i < session.pack.steps.length; i++)
                          _Place(
                            number: i + 1,
                            picture: i < session.placedCount
                                ? widget.pictures[session.pack.steps[i].picture]
                                : null,
                            icon: widget.icons[session.pack.steps[i].picture],
                            filled: i < session.placedCount,
                            next: i == session.placedCount,
                            color: widget.color,
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(12),
                        child: Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 16,
                          runSpacing: 16,
                          children: [
                            for (final i in session.pool)
                              StepCard(
                                key: ValueKey(session.pack.steps[i].id),
                                picture: widget
                                    .pictures[session.pack.steps[i].picture],
                                icon:
                                    widget.icons[session.pack.steps[i].picture],
                                label: session.pack.steps[i].word(_lang),
                                color: widget.color,
                                glow: _showHint && session.hint == i,
                                wobble: _wobble == i,
                                onTap: () => _tap(i),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _Place extends StatelessWidget {
  const _Place({
    required this.number,
    required this.picture,
    this.icon,
    required this.filled,
    required this.next,
    required this.color,
  });

  final int number;
  final String? picture;
  final IconData? icon;
  final bool filled;
  final bool next;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      width: 76,
      height: 76,
      decoration: BoxDecoration(
        color: filled ? Colors.white : Colors.white.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: next ? const Color(0xFFD9A441) : color,
          width: next ? 5 : 2,
        ),
      ),
      child: Center(
        child: filled
            ? PictureArt(
                picture,
                size: 60,
                fallback: icon ?? Icons.help_rounded,
                fallbackColor: color,
              )
            : Text('$number', style: TextStyle(fontSize: 28, color: color)),
      ),
    );
  }
}

/// A big card for one step. Pictures carry the meaning; the word is for
/// grown-ups reading along.
class StepCard extends StatelessWidget {
  const StepCard({
    super.key,
    required this.picture,
    this.icon,
    required this.label,
    required this.color,
    required this.glow,
    required this.wobble,
    required this.onTap,
  });

  final String? picture;
  final IconData? icon;
  final String label;
  final Color color;
  final bool glow;
  final bool wobble;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: wobble ? 1 : 0),
        duration: const Duration(milliseconds: 400),
        builder: (context, t, child) =>
            Transform.rotate(angle: sin(t * pi * 4) * 0.08, child: child),
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          elevation: glow ? 10 : 3,
          child: InkWell(
            borderRadius: BorderRadius.circular(24),
            onTap: onTap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              width: 150,
              constraints: const BoxConstraints(minHeight: 150),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: glow ? const Color(0xFFD9A441) : color,
                  width: glow ? 7 : 3,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  PictureArt(
                    picture,
                    size: 96,
                    fallback: icon ?? Icons.help_rounded,
                    fallbackColor: color,
                  ),
                  const SizedBox(height: 6),
                  ExcludeSemantics(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 15),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
