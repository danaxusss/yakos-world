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
import '../picture_pick/picture_catalog.dart';
import 'scratch_reveal.dart';
import '../../widgets/game_frame.dart';

/// Colours of the cover tiles, in a cheerful repeating order.
const List<Color> scratchTileColors = [
  Color(0xFFE76F51),
  Color(0xFFF4A261),
  Color(0xFFE9C46A),
  Color(0xFF2A9D8F),
  Color(0xFF6B5CA5),
  Color(0xFF4E9A8A),
];

/// "Scratch to reveal" on the Zoo island: rub the coloured tiles away to
/// find the hidden animal, which then says its name.
class ScratchScreen extends StatefulWidget {
  const ScratchScreen({
    super.key,
    this.random,
    this.rounds = 5,
    this.category = 'animals',
  });

  final Random? random;
  final int rounds;

  /// Picture catalogue category to hide: `animals` or `things`.
  final String category;

  @override
  State<ScratchScreen> createState() => _ScratchScreenState();
}

class _ScratchScreenState extends State<ScratchScreen> {
  PictureCatalog? _catalog;
  ScratchSession? _session;
  String _sessionId = '';
  FriendReaction _reaction = FriendReaction.hello;
  bool _celebrating = false;
  DateTime _lastSound = DateTime.fromMillisecondsSinceEpoch(0);
  Timer? _next;

  AppServices get _services => AppServices.of(context);
  String get _lang => Localizations.localeOf(context).languageCode;
  int? get _profileId => _services.settings.activeProfile?.id;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_catalog != null) return;
    PictureCatalog.load().then((catalog) {
      if (!mounted) return;
      _catalog = catalog;
      _start();
    });
  }

  @override
  void dispose() {
    _next?.cancel();
    super.dispose();
  }

  void _start() {
    final ids = [
      for (final p in _catalog!.pictures)
        if (p.category == widget.category) p.id,
    ];
    setState(() {
      _sessionId = DateTime.now().microsecondsSinceEpoch.toString();
      _session = ScratchSession(
        band: _services.settings.ageBand,
        pictures: ids,
        totalRounds: widget.rounds,
        random: widget.random,
      );
      _celebrating = false;
      _reaction = _reaction.next(YakoMotion.wave);
    });
    _ask();
  }

  void _say(String text, List<String> clips) =>
      _services.voice.say(Utterance(text, clips: clips), language: _lang);

  String _ui(String key) => 'assets/audio/$_lang/ui/$key.mp3';

  void _ask() {
    if (_session == null || _celebrating) return;
    final l10n = AppLocalizations.of(context);
    _say(l10n.scratchInstruction, [_ui('scratchInstruction')]);
  }

  void _rubAt(Offset local, Size size) {
    final session = _session;
    if (session == null) return;
    final tile = session.tileAt(local.dx / size.width, local.dy / size.height);
    if (tile == null) return;
    // Mirrored in RTL: the tiles are laid out from the start edge.
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final index = rtl
        ? (tile ~/ session.columns) * session.columns +
              (session.columns - 1 - tile % session.columns)
        : tile;
    switch (session.rub(index)) {
      case ScratchOutcome.cleared:
        final now = DateTime.now();
        if (now.difference(_lastSound).inMilliseconds > 120) {
          _lastSound = now;
          _services.sounds.play(Sfx.tap);
        }
        setState(() {});
      case ScratchOutcome.revealed:
        _revealed();
      case ScratchOutcome.ignored:
        break;
    }
  }

  void _revealed() {
    final session = _session!;
    final picture = _catalog![session.picture];
    _services.sounds.play(Sfx.correct);
    unawaited(
      _services.db.recordAttempt(
        profileId: _profileId,
        skillId: 'words.scratch.${picture.id}',
        sessionId: _sessionId,
        correct: true,
      ),
    );
    _say(picture.word(_lang), [picture.wordClip(_lang)]);
    setState(() => _reaction = _reaction.next(YakoMotion.celebrate));
    _next = Timer(const Duration(milliseconds: 2600), _advance);
  }

  void _sayPicture() {
    final session = _session;
    if (session == null || !session.isRevealed) return;
    final picture = _catalog![session.picture];
    _say(picture.word(_lang), [picture.wordClip(_lang)]);
    setState(() => _reaction = _reaction.next(YakoMotion.giggle));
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
    _ask();
  }

  @override
  Widget build(BuildContext context) {
    final session = _session;
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: const Color(0xFFE3F1EC),
      body: SafeArea(
        child: GameFrame.friend(
          friendBar: FriendGameBar(
            friend: Friend.bellarej,
            reaction: _reaction,
            onRepeat: _celebrating ? null : _ask,
          ),
          children: [
            if (session == null)
              const Expanded(child: SizedBox())
            else if (_celebrating)
              Expanded(
                child: PlayAgainButton(onPressed: () => setState(_start)),
              )
            else
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Center(
                    child: AspectRatio(
                      aspectRatio: session.columns / session.rows,
                      child: Semantics(
                        label: l10n.scratchInstruction,
                        child: _Board(
                          key: ValueKey('board${session.roundIndex}'),
                          session: session,
                          picture: _catalog![session.picture].asset,
                          onRub: _rubAt,
                          onTapPicture: _sayPicture,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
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
}

/// Colour behind the tiles, seen in the thin gaps between them.
const scratchGapColor = Color(0xFFD5E6DF);

/// The picture under its cover of tiles. Touches and drags rub tiles off.
class _Board extends StatelessWidget {
  const _Board({
    super.key,
    required this.session,
    required this.picture,
    required this.onRub,
    required this.onTapPicture,
  });

  final ScratchSession session;
  final String picture;
  final void Function(Offset local, Size size) onRub;
  final VoidCallback onTapPicture;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final size = c.biggest;
      final tileW = size.width / session.columns;
      final tileH = size.height / session.rows;
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (d) =>
            session.isRevealed ? onTapPicture() : onRub(d.localPosition, size),
        onPanStart: (d) => onRub(d.localPosition, size),
        onPanUpdate: (d) => onRub(d.localPosition, size),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: Stack(
            children: [
              Positioned.fill(
                child: ColoredBox(
                  color: Colors.white,
                  child: Center(
                    child: AnimatedScale(
                      scale: session.isRevealed ? 1.1 : 1,
                      duration: const Duration(milliseconds: 500),
                      curve: Curves.elasticOut,
                      child: PictureArt(
                        picture,
                        size: min(size.width, size.height) * 0.85,
                        fallback: Icons.pets_rounded,
                      ),
                    ),
                  ),
                ),
              ),
              for (var i = 0; i < session.tileCount; i++)
                PositionedDirectional(
                  start: (i % session.columns) * tileW,
                  top: (i ~/ session.columns) * tileH,
                  width: tileW,
                  height: tileH,
                  child: IgnorePointer(
                    child: AnimatedOpacity(
                      opacity: session.isCovered(i) ? 1 : 0,
                      duration: const Duration(milliseconds: 250),
                      // A solid backing fills the gaps between tiles so no
                      // edge of the hidden picture shows through them.
                      child: ColoredBox(
                        color: scratchGapColor,
                        child: AnimatedScale(
                          scale: session.isCovered(i) ? 1 : 0.3,
                          duration: const Duration(milliseconds: 250),
                          child: Container(
                            margin: const EdgeInsets.all(1.5),
                            decoration: BoxDecoration(
                              color:
                                  scratchTileColors[(i * 7 +
                                          i ~/ session.columns) %
                                      scratchTileColors.length],
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.star_rounded,
                              color: Color(0x55FFFFFF),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}
