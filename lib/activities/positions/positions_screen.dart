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
import '../../widgets/prop_picture.dart';
import '../picture_pick/picture_catalog.dart';
import '../tap_choice/tap_choice_session.dart';
import 'positions.dart';
import '../../widgets/game_frame.dart';

/// ARB key and text of the question for [place], e.g. "Which one is on the
/// crate?".
(String, String) placeQuestion(AppLocalizations l10n, Place place) =>
    switch (place) {
      Place.on => ('placesAskOn', l10n.placesAskOn),
      Place.under => ('placesAskUnder', l10n.placesAskUnder),
      Place.inside => ('placesAskIn', l10n.placesAskIn),
      Place.nextTo => ('placesAskNextTo', l10n.placesAskNextTo),
    };

/// ARB key and text of the place itself, e.g. "On the crate!".
(String, String) placeName(AppLocalizations l10n, Place place) =>
    switch (place) {
      Place.on => ('placesOn', l10n.placesOn),
      Place.under => ('placesUnder', l10n.placesUnder),
      Place.inside => ('placesIn', l10n.placesIn),
      Place.nextTo => ('placesNextTo', l10n.placesNextTo),
    };

/// "Where is it?" on Logic Forest: hear "on", "under", "in" or "next to"
/// and tap the scene that shows it.
class PlacesScreen extends StatefulWidget {
  const PlacesScreen({super.key, this.random, this.rounds = 5});

  final Random? random;
  final int rounds;

  @override
  State<PlacesScreen> createState() => _PlacesScreenState();
}

class _PlacesScreenState extends State<PlacesScreen> {
  PictureCatalog? _catalog;
  PlacesSession? _session;
  String _sessionId = '';
  FriendReaction _reaction = FriendReaction.hello;
  bool _celebrating = false;
  final Map<int, int> _wobbles = {};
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
    setState(() {
      _sessionId = DateTime.now().microsecondsSinceEpoch.toString();
      _session = PlacesSession(
        band: _services.settings.ageBand,
        animals: [
          for (final p in _catalog!.pictures)
            if (p.category == 'animals') p.id,
        ],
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
    final session = _session;
    if (session == null || _celebrating) return;
    final (key, text) = placeQuestion(
      AppLocalizations.of(context),
      session.current.target,
    );
    _say(text, [_ui(key)]);
  }

  void _tap(int index) {
    final session = _session!;
    final l10n = AppLocalizations.of(context);
    final place = session.current.choices[index];
    switch (session.tap(index)) {
      case TapOutcome.correct:
        _services.sounds.play(Sfx.correct);
        unawaited(
          _services.db.recordAttempt(
            profileId: _profileId,
            skillId: 'logic.place.${place.name}',
            sessionId: _sessionId,
            correct: session.firstTry,
          ),
        );
        final (key, text) = placeName(l10n, place);
        _say(text, [_ui(key)]);
        setState(() => _reaction = _reaction.next(YakoMotion.celebrate));
        _next = Timer(const Duration(milliseconds: 2200), _advance);
      case TapOutcome.explored:
        // Toddlers: every scene is named; nothing is wrong.
        _services.sounds.play(Sfx.tap);
        final (key, text) = placeName(l10n, place);
        _say(text, [_ui(key)]);
        setState(() {
          _wobbles[index] = (_wobbles[index] ?? 0) + 1;
          _reaction = _reaction.next(YakoMotion.giggle);
        });
      case TapOutcome.tryAgain:
        _services.sounds.play(Sfx.tryAgain);
        setState(() {
          _wobbles[index] = (_wobbles[index] ?? 0) + 1;
          _reaction = _reaction.next(YakoMotion.encourage);
        });
        _ask();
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
        _reaction = _reaction.next(YakoMotion.celebrate);
      });
      return;
    }
    session.next();
    _wobbles.clear();
    setState(() => _reaction = _reaction.next(YakoMotion.idle));
    _ask();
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
      final round = session.current;
      final animal = _catalog![round.animal].asset;
      body = Expanded(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: LayoutBuilder(
            builder: (context, c) {
              final n = round.choices.length;
              // Two rows of two when four scenes would be too narrow.
              final perRow = n == 4 && c.maxWidth < c.maxHeight * 2.4 ? 2 : n;
              final rows = (n / perRow).ceil();
              final side = min(
                (c.maxWidth - 16 * perRow) / perRow,
                (c.maxHeight - 16 * rows) / rows,
              );
              return Center(
                child: Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 16,
                  runSpacing: 16,
                  children: [
                    for (var i = 0; i < n; i++)
                      _SceneCard(
                        key: ValueKey('scene${round.choices[i].name}'),
                        place: round.choices[i],
                        animal: animal,
                        size: side,
                        wobble: _wobbles[i] ?? 0,
                        solved: session.isSolved && i == round.answer,
                        label: placeName(l10n, round.choices[i]).$2,
                        onTap: () => _tap(i),
                      ),
                  ],
                ),
              );
            },
          ),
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
}

/// A square scene: a crate on legs, and the animal on, under, in or next to
/// it.
class _SceneCard extends StatefulWidget {
  const _SceneCard({
    super.key,
    required this.place,
    required this.animal,
    required this.size,
    required this.wobble,
    required this.solved,
    required this.label,
    required this.onTap,
  });

  final Place place;
  final String animal;
  final double size;
  final int wobble;
  final bool solved;
  final String label;
  final VoidCallback onTap;

  @override
  State<_SceneCard> createState() => _SceneCardState();
}

class _SceneCardState extends State<_SceneCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 400),
  );

  @override
  void didUpdateWidget(_SceneCard old) {
    super.didUpdateWidget(old);
    if (widget.wobble != old.wobble) _shake.forward(from: 0);
  }

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    // The crate: body from 40% of the height, legs down to the ground at 88%.
    const crateLeft = 0.2, crateRight = 0.6;
    const middle = (crateLeft + crateRight) / 2;
    const crateTop = 0.40, ground = 0.88;
    final big = s * 0.3;
    final small = s * 0.2;
    Widget animal(double size) =>
        PictureArt(widget.animal, size: size, fallback: Icons.pets_rounded);
    final Widget placed = switch (widget.place) {
      Place.on => PositionedDirectional(
        start: s * middle - big / 2,
        top: s * crateTop - big,
        child: animal(big),
      ),
      Place.inside => PositionedDirectional(
        start: s * middle - big / 2,
        top: s * crateTop - big * 0.6,
        child: animal(big),
      ),
      Place.under => PositionedDirectional(
        start: s * middle - small / 2,
        top: s * ground - small,
        child: animal(small),
      ),
      Place.nextTo => PositionedDirectional(
        start: s * crateRight + s * 0.05,
        top: s * ground - big,
        child: animal(big),
      ),
    };
    final crate = PositionedDirectional(
      start: s * crateLeft,
      top: s * crateTop,
      width: s * (crateRight - crateLeft),
      height: s * (ground - crateTop),
      child: Stack(
        children: [
          const Positioned.fill(child: CustomPaint(painter: _CratePainter())),
          Align(
            alignment: Alignment.topCenter,
            child: FractionallySizedBox(
              heightFactor: _crateBody,
              child: Image.asset(
                propPath('crate_front'),
                fit: BoxFit.fill,
                filterQuality: FilterQuality.medium,
                excludeFromSemantics: true,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
          ),
        ],
      ),
    );
    return AnimatedBuilder(
      animation: _shake,
      builder: (context, child) => Transform.translate(
        offset: Offset(sin(_shake.value * pi * 6) * 8 * (1 - _shake.value), 0),
        child: child,
      ),
      child: Semantics(
        button: true,
        label: widget.label,
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            width: s,
            height: s,
            decoration: BoxDecoration(
              color: const Color(0xFFFFFDF5),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: widget.solved
                    ? const Color(0xFF7A8B3C)
                    : const Color(0x22000000),
                width: widget.solved ? 6 : 2,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: Stack(
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    top: s * ground,
                    bottom: 0,
                    child: const ColoredBox(color: Color(0xFFB9D98A)),
                  ),
                  // In the crate, the front of the crate hides the legs of
                  // the animal; elsewhere the animal is in front.
                  if (widget.place == Place.inside) ...[
                    placed,
                    crate,
                  ] else ...[
                    crate,
                    placed,
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A wooden crate standing on four short legs, open at the top.
/// Height of the crate itself; the rest is its legs.
const double _crateBody = 0.58;

/// The legs, and a plain crate under the picture.
class _CratePainter extends CustomPainter {
  const _CratePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final bodyH = h * _crateBody;
    final wood = Paint()..color = const Color(0xFFC68B4E);
    final dark = Paint()..color = const Color(0xFF8A5A2B);
    final legW = w * 0.08;
    for (final x in [w * 0.04, w * 0.96 - legW]) {
      canvas.drawRect(Rect.fromLTWH(x, bodyH - 2, legW, h - bodyH + 2), dark);
    }
    final body = RRect.fromLTRBR(0, 0, w, bodyH, const Radius.circular(6));
    canvas.drawRRect(body, wood);
    final line = Paint()
      ..color = const Color(0xFF8A5A2B)
      ..strokeWidth = 3;
    for (var i = 1; i < 3; i++) {
      canvas.drawLine(Offset(0, bodyH * i / 3), Offset(w, bodyH * i / 3), line);
    }
    canvas.drawRRect(
      body,
      Paint()
        ..color = const Color(0xFF8A5A2B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
  }

  @override
  bool shouldRepaint(_CratePainter old) => false;
}
