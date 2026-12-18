import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../app/app_services.dart';
import '../../app/theme.dart';
import '../../audio/sounds.dart';
import '../../audio/voice.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../profiles/age_band.dart';
import '../../rewards/celebration.dart';
import '../../widgets/big_round_button.dart';
import '../../widgets/emoji_picture.dart';
import '../../widgets/yako_image.dart';
import '../tap_choice/tap_choice_session.dart' show TapOutcome;
import 'baby_animals.dart';

/// Baby animals on Discovery Zoo (ages 2–5): a baby looks for its mother, or
/// an animal for its home. The child taps the right big card.
class BabyAnimalsScreen extends StatefulWidget {
  const BabyAnimalsScreen({super.key, this.random});

  final Random? random;

  @override
  State<BabyAnimalsScreen> createState() => _BabyAnimalsScreenState();
}

class _BabyAnimalsScreenState extends State<BabyAnimalsScreen> {
  BabyAnimalsPack? _pack;
  BabyAnimalsSession? _session;
  String _sessionId = '';
  YakoPose _yako = YakoPose.listening;
  bool _celebrating = false;
  Timer? _next;
  final Map<String, int> _wobbles = {};
  String? _found;

  AppServices get _services => AppServices.of(context);
  String get _lang => Localizations.localeOf(context).languageCode;

  @override
  void initState() {
    super.initState();
    BabyAnimalsPack.load().then((pack) {
      if (!mounted) return;
      _pack = pack;
      _start();
    });
  }

  @override
  void dispose() {
    _next?.cancel();
    super.dispose();
  }

  void _say(String text, List<String> clips) =>
      _services.voice.say(Utterance(text, clips: clips), language: _lang);

  String _ui(String key) => 'assets/audio/$_lang/ui/$key.mp3';

  void _start() {
    final band = _services.settings.ageBand;
    setState(() {
      _sessionId = DateTime.now().microsecondsSinceEpoch.toString();
      _session = BabyAnimalsSession(
        pairs: _pack!.pairs,
        totalRounds: _pack!.rounds,
        errorless: band.errorless,
        choiceCount: band == AgeBand.littleExplorers ? 2 : 3,
        random: widget.random,
      );
      _celebrating = false;
      _found = null;
      _wobbles.clear();
      _yako = YakoPose.listening;
    });
    _ask();
  }

  void _ask() {
    final session = _session;
    if (session == null || _celebrating) return;
    final l10n = AppLocalizations.of(context);
    final target = session.current.target;
    final name = target.the(_lang);
    final (text, key) = switch (target.kind) {
      PairKind.mother => (l10n.babyAnimalsMother(name), 'babyAnimalsMother'),
      PairKind.home => (l10n.babyAnimalsHome(name), 'babyAnimalsHome'),
    };
    _say(text, [_ui(key), _pack!.nameClip(_lang, target)]);
  }

  void _onTap(AnimalPair choice) {
    final session = _session;
    if (session == null) return;
    final l10n = AppLocalizations.of(context);
    final pack = _pack!;
    final target = session.current.target;
    switch (session.tap(choice)) {
      case TapOutcome.correct:
        unawaited(
          _services.db.recordAttempt(
            profileId: _services.settings.activeProfile?.id,
            skillId: 'zoo.baby.${target.kind.name}',
            sessionId: _sessionId,
            correct: session.current.firstTry,
          ),
        );
        _say('${choice.answerWord(_lang)}! ${l10n.praiseGreat}', [
          pack.answerClip(_lang, choice),
          _ui('praiseGreat'),
        ]);
        setState(() {
          _found = choice.id;
          _yako = YakoPose.laughing;
        });
        _next = Timer(const Duration(milliseconds: 2200), _advance);
      case TapOutcome.tryAgain:
        _services.sounds.play(Sfx.tryAgain);
        _ask();
        setState(() {
          _wobbles[choice.id] = (_wobbles[choice.id] ?? 0) + 1;
          _yako = YakoPose.thinking;
        });
      case TapOutcome.explored:
        _say(choice.answerWord(_lang), [pack.answerClip(_lang, choice)]);
        setState(() {
          _wobbles[choice.id] = (_wobbles[choice.id] ?? 0) + 1;
          _yako = YakoPose.happy;
        });
      case TapOutcome.ignored:
        break;
    }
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
        _yako = YakoPose.jumping;
      });
      return;
    }
    session.next();
    setState(() {
      _found = null;
      _wobbles.clear();
      _yako = YakoPose.listening;
    });
    _ask();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final session = _session;
    return Scaffold(
      backgroundColor: const Color(0xFFE4F1EC),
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
                          child: Center(child: YakoImage(_yako, height: 110)),
                        ),
                        if (!_celebrating)
                          BigRoundButton(
                            icon: Icons.volume_up_rounded,
                            label: l10n.repeatButton,
                            color: YakoColors.terracotta,
                            onPressed: _ask,
                          ),
                      ],
                    ),
                  ),
                  if (_celebrating)
                    Expanded(
                      child: Center(
                        child: BigRoundButton(
                          icon: Icons.replay_rounded,
                          label: l10n.playAgainButton,
                          size: 140,
                          onPressed: _start,
                        ),
                      ),
                    )
                  else ...[
                    Expanded(
                      flex: 2,
                      child: _SeekerCard(
                        key: ValueKey('seeker${session.finishedRounds}'),
                        pair: session.current.target,
                        found: _found != null,
                        label: session.current.target.the(_lang),
                        onTap: _ask,
                      ),
                    ),
                    Expanded(
                      flex: 3,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            for (final choice in session.current.choices)
                              Flexible(
                                child: _PictureCard(
                                  key: ValueKey(
                                    '${session.finishedRounds}/${choice.id}',
                                  ),
                                  picture: choice.to,
                                  art: choice.toArt,
                                  label: choice.answerWord(_lang),
                                  wobbles: _wobbles[choice.id] ?? 0,
                                  found: _found == choice.id,
                                  onTap: () => _onTap(choice),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < session.totalRounds; i++)
                          Icon(
                            i < session.finishedRounds
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            size: 40,
                            color: const Color(0xFF4E9A8A),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

/// The baby or animal at the top. It hops gently, and happily once found.
class _SeekerCard extends StatefulWidget {
  const _SeekerCard({
    super.key,
    required this.pair,
    required this.found,
    required this.label,
    required this.onTap,
  });

  final AnimalPair pair;
  final bool found;
  final String label;
  final VoidCallback onTap;

  @override
  State<_SeekerCard> createState() => _SeekerCardState();
}

class _SeekerCardState extends State<_SeekerCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _hop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..forward();

  @override
  void didUpdateWidget(_SeekerCard old) {
    super.didUpdateWidget(old);
    if (widget.found && !old.found) _hop.forward(from: 0);
  }

  @override
  void dispose() {
    _hop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: widget.label,
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedBuilder(
          animation: _hop,
          builder: (context, child) => Transform.translate(
            offset: Offset(0, -sin(_hop.value * pi * 2).abs() * 18),
            child: child,
          ),
          child: Center(
            child: AspectRatio(
              aspectRatio: 1,
              child: Container(
                margin: const EdgeInsets.all(8),
                constraints: const BoxConstraints(minWidth: minTouchTarget),
                decoration: BoxDecoration(
                  color: widget.found ? const Color(0xFFFFF4D6) : Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: const [
                    BoxShadow(blurRadius: 6, color: Color(0x33000000)),
                  ],
                ),
                padding: const EdgeInsets.all(16),
                child: ExcludeSemantics(
                  child: AnimalArt(widget.pair.fromArt, widget.pair.from),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A big tappable card with a picture. Shakes when [wobbles] goes up and
/// grows when [found].
class _PictureCard extends StatefulWidget {
  const _PictureCard({
    super.key,
    required this.picture,
    this.art,
    required this.label,
    required this.onTap,
    this.wobbles = 0,
    this.found = false,
  });

  static const double minSize = 120;
  static const double maxSize = 220;

  final String picture;
  final String? art;
  final String label;
  final VoidCallback onTap;
  final int wobbles;
  final bool found;

  @override
  State<_PictureCard> createState() => _PictureCardState();
}

class _PictureCardState extends State<_PictureCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 400),
  );

  @override
  void didUpdateWidget(_PictureCard old) {
    super.didUpdateWidget(old);
    if (widget.wobbles != old.wobbles) _shake.forward(from: 0);
  }

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final side = min(
          c.maxWidth,
          c.maxHeight,
        ).clamp(_PictureCard.minSize, _PictureCard.maxSize).toDouble();
        return Center(
          child: AnimatedBuilder(
            animation: _shake,
            builder: (context, child) => Transform.rotate(
              angle: sin(_shake.value * pi * 4) * 0.1 * (1 - _shake.value),
              child: child,
            ),
            child: AnimatedScale(
              scale: widget.found ? 1.15 : 1,
              duration: const Duration(milliseconds: 300),
              curve: Curves.elasticOut,
              child: Semantics(
                button: true,
                label: widget.label,
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Material(
                    color: Colors.white,
                    elevation: widget.found ? 8 : 3,
                    borderRadius: BorderRadius.circular(28),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(28),
                      onTap: widget.onTap,
                      child: Container(
                        width: side - 16,
                        height: side - 16,
                        padding: const EdgeInsets.all(18),
                        decoration: widget.found
                            ? BoxDecoration(
                                borderRadius: BorderRadius.circular(28),
                                border: Border.all(
                                  color: YakoColors.olive,
                                  width: 6,
                                ),
                              )
                            : null,
                        child: ExcludeSemantics(
                          child: AnimalArt(widget.art, widget.picture),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// An animal picture filling its box: the illustration, or the emoji if the
/// picture is missing.
class AnimalArt extends StatelessWidget {
  const AnimalArt(this.asset, this.emoji, {super.key});

  final String? asset;
  final String emoji;

  @override
  Widget build(BuildContext context) {
    final fallback = EmojiPicture(emoji);
    final path = asset;
    if (path == null) return fallback;
    return Image.asset(
      path,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      errorBuilder: (_, _, _) => fallback,
    );
  }
}
