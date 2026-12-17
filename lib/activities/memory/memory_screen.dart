import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../app/app_services.dart';
import '../../app/theme.dart';
import '../../audio/voice.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../widgets/big_round_button.dart';
import '../../widgets/yako_image.dart';
import 'memory_pack.dart';
import 'memory_session.dart';

/// Pictures for the memory cards: built-in icons until the illustrator's
/// pictures arrive.
const Map<String, (IconData, Color)> memoryPictures = {
  'sun': (Icons.wb_sunny_rounded, Color(0xFFE08A2E)),
  'star': (Icons.star_rounded, Color(0xFFD9A441)),
  'heart': (Icons.favorite_rounded, Color(0xFFC94F6D)),
  'flower': (Icons.local_florist_rounded, Color(0xFF7A8B3C)),
  'car': (Icons.directions_car_rounded, Color(0xFF2B7A9B)),
  'boat': (Icons.sailing_rounded, Color(0xFF4E9A8A)),
  'cake': (Icons.cake_rounded, Color(0xFFC8643B)),
  'bee': (Icons.emoji_nature_rounded, Color(0xFFB8860B)),
  'moon': (Icons.nightlight_round, Color(0xFF6B5CA5)),
  'tree': (Icons.park_rounded, Color(0xFF3E8E5E)),
};

/// Memory match: turn two cards; same picture stays up. Board size follows
/// the child's age band.
class MemoryScreen extends StatefulWidget {
  const MemoryScreen({super.key, this.random});

  final Random? random;

  @override
  State<MemoryScreen> createState() => _MemoryScreenState();
}

class _MemoryScreenState extends State<MemoryScreen> {
  MemoryPack? _pack;
  MemorySession? _session;
  YakoPose _yako = YakoPose.curious;
  Timer? _turnBack;

  AppServices get _services => AppServices.of(context);
  String get _lang => Localizations.localeOf(context).languageCode;

  @override
  void initState() {
    super.initState();
    MemoryPack.load().then((pack) {
      if (!mounted) return;
      _pack = pack;
      _start();
    });
  }

  @override
  void dispose() {
    _turnBack?.cancel();
    super.dispose();
  }

  void _say(String text, List<String> clips) =>
      _services.voice.say(Utterance(text, clips: clips), language: _lang);

  String _ui(String key) => 'assets/audio/$_lang/ui/$key.mp3';

  void _start() {
    setState(() {
      _session = MemorySession(
        items: _pack!.items,
        pairs: pairsFor(_services.settings.ageBand),
        random: widget.random,
      );
      _yako = YakoPose.curious;
    });
    _sayInstruction();
  }

  void _sayInstruction() {
    final l10n = AppLocalizations.of(context);
    _say(l10n.memoryInstruction, [_ui('memoryInstruction')]);
  }

  void _flip(int index) {
    final session = _session!;
    final l10n = AppLocalizations.of(context);
    final card = session.cards[index];
    final outcome = session.flip(index);
    if (outcome == FlipOutcome.ignored) return;
    final word = card.item.word(_lang);
    final wordClip = _pack!.wordClip(_lang, card.item);
    switch (outcome) {
      case FlipOutcome.first:
        _say(word, [wordClip]);
      case FlipOutcome.match:
        if (session.isFinished) {
          _say('$word! ${l10n.celebration}', [wordClip, _ui('celebration')]);
          _yako = YakoPose.jumping;
        } else {
          _say('$word! ${l10n.praiseGreat}', [wordClip, _ui('praiseGreat')]);
          _yako = YakoPose.laughing;
        }
      case FlipOutcome.different:
        _say(word, [wordClip]);
        _yako = YakoPose.thinking;
        _turnBack = Timer(const Duration(milliseconds: 1400), () {
          if (!mounted) return;
          setState(() {
            session.turnBack();
            _yako = YakoPose.curious;
          });
        });
      case FlipOutcome.ignored:
        break;
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final session = _session;
    return Scaffold(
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
                          child: Center(child: YakoImage(_yako, height: 150)),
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
                  Expanded(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: _Board(session: session, onFlip: _flip),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _Board extends StatelessWidget {
  const _Board({required this.session, required this.onFlip});

  final MemorySession session;
  final void Function(int index) onFlip;

  @override
  Widget build(BuildContext context) {
    final count = session.cards.length;
    final columns = count <= 4 ? count : (count == 6 ? 3 : 4);
    return LayoutBuilder(
      builder: (context, constraints) {
        final rows = (count / columns).ceil();
        final size = min(
          min(constraints.maxWidth / columns, constraints.maxHeight / rows) -
              16,
          200.0,
        ).clamp(minTouchTarget + 24, 200.0);
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var r = 0; r < rows; r++)
              Padding(
                padding: const EdgeInsets.all(8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (
                      var i = r * columns;
                      i < min((r + 1) * columns, count);
                      i++
                    )
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: SizedBox(
                          width: size,
                          height: size,
                          child: MemoryCardView(
                            card: session.cards[i],
                            onTap: () => onFlip(i),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

class MemoryCardView extends StatelessWidget {
  const MemoryCardView({super.key, required this.card, required this.onTap});

  final MemoryCard card;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final up = card.faceUp || card.matched;
    final (icon, color) =
        memoryPictures[card.item.id] ?? (Icons.help_rounded, Colors.grey);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        transitionBuilder: (child, animation) => AnimatedBuilder(
          animation: animation,
          child: child,
          builder: (context, child) => Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..rotateY((1 - animation.value) * pi / 2),
            child: child,
          ),
        ),
        child: AnimatedScale(
          key: ValueKey(up),
          scale: card.matched ? 1.05 : 1,
          duration: const Duration(milliseconds: 200),
          child: Container(
            width: double.infinity,
            height: double.infinity,
            decoration: BoxDecoration(
              color: up ? Colors.white : YakoColors.sea,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: card.matched ? const Color(0xFFD9A441) : Colors.white,
                width: 6,
              ),
              boxShadow: const [
                BoxShadow(blurRadius: 6, color: Color(0x33000000)),
              ],
            ),
            child: LayoutBuilder(
              builder: (context, c) => Icon(
                up ? icon : Icons.star_rounded,
                size: c.maxWidth * 0.6,
                color: up ? color : const Color(0x66FFFFFF),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
