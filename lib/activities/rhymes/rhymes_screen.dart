import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app/app_services.dart';
import '../../app/theme.dart';
import '../../audio/sounds.dart';
import '../../audio/voice.dart';
import '../../characters/friends.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../rewards/celebration.dart';
import '../../widgets/big_round_button.dart';
import 'rhyme_pack.dart';

const Color rhymeColor = Color(0xFFC94F6D);

/// Nursery rhymes as a read-along on Music Studio. The child picks a rhyme
/// card; the rhyme is shown line by line, the current line lights up and
/// the app's voice reads it, and tapping any line reads it again. There is
/// nothing to get wrong. (Songs come later, with real recordings.)
class RhymesScreen extends StatefulWidget {
  const RhymesScreen({super.key, this.pack});

  /// Injected in tests; loaded for the UI language otherwise.
  final RhymePack? pack;

  @override
  State<RhymesScreen> createState() => _RhymesScreenState();
}

class _RhymesScreenState extends State<RhymesScreen> {
  RhymePack? _pack;
  ReadAlong? _reading;
  Timer? _timer;
  YakoMotion _mimi = YakoMotion.wave;
  bool _celebrated = false;
  List<GlobalKey> _lineKeys = const [];

  AppServices get _services => AppServices.of(context);
  String get _lang => Localizations.localeOf(context).languageCode;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final pack = widget.pack ?? await _load(_lang);
      if (!mounted) return;
      setState(() => _pack = pack);
      _askToPick();
    });
  }

  static Future<RhymePack> _load(String language) async {
    try {
      return await RhymePack.load(language);
    } catch (_) {
      return RhymePack.load('en');
    }
  }

  @override
  void dispose() {
    _stopTimer();
    super.dispose();
  }

  Future<void> _say(String text, String clip) =>
      _services.voice.say(Utterance(text, clips: [clip]), language: _lang);

  String _ui(String key) => 'assets/audio/$_lang/ui/$key.mp3';

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
  }

  /// Calls [then] once [line] had its time on screen and its recording, if
  /// any, is over, so a slow recording is never cut off by the next line.
  void _after(String line, Future<void> said, VoidCallback then) {
    _stopTimer();
    late final Timer timer;
    timer = Timer(ReadAlong.lineDuration(line), () async {
      await said;
      if (mounted && identical(_timer, timer)) then();
    });
    _timer = timer;
  }

  void _askToPick() {
    final l10n = AppLocalizations.of(context);
    unawaited(_say(l10n.rhymesPick, _ui('rhymesPick')));
  }

  void _open(Rhyme rhyme) {
    _stopTimer();
    setState(() {
      _reading = ReadAlong(rhyme);
      _lineKeys = [for (final _ in rhyme.lines) GlobalKey()];
      _mimi = YakoMotion.think;
    });
    _after(
      rhyme.title,
      _say(rhyme.title, rhyme.clip(_lang, 0)),
      _readFromStart,
    );
  }

  void _closeRhyme() {
    _stopTimer();
    _services.voice.stop();
    setState(() {
      _reading = null;
      _mimi = YakoMotion.wave;
    });
    _askToPick();
  }

  void _readFromStart() {
    final reading = _reading;
    if (!mounted || reading == null) return;
    _stopTimer();
    setState(() => reading.start());
    _readCurrent();
  }

  void _readCurrent() {
    final reading = _reading;
    final at = reading?.current;
    if (reading == null || at == null) return;
    final line = reading.rhyme.lines[at];
    _showLine(at);
    _after(line, _say(line, reading.rhyme.clip(_lang, at + 1)), () {
      if (!reading.playing) return;
      final more = reading.next();
      setState(() {});
      more ? _readCurrent() : _finish();
    });
  }

  void _finish() {
    final l10n = AppLocalizations.of(context);
    setState(() => _mimi = YakoMotion.celebrate);
    _services.sounds.play(Sfx.star);
    if (!_celebrated) {
      _celebrated = true;
      unawaited(celebrateFinish(context));
    }
    _timer = Timer(const Duration(milliseconds: 1200), () {
      if (mounted) unawaited(_say(l10n.rhymesTapLine, _ui('rhymesTapLine')));
    });
  }

  void _tapLine(int index) {
    final reading = _reading;
    if (reading == null) return;
    _stopTimer();
    setState(() {
      reading.tapLine(index);
      _mimi = YakoMotion.encourage;
    });
    unawaited(
      _say(reading.rhyme.lines[index], reading.rhyme.clip(_lang, index + 1)),
    );
  }

  void _showLine(int index) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || index >= _lineKeys.length) return;
      final context = _lineKeys[index].currentContext;
      if (context == null) return;
      final reduceMotion =
          MediaQuery.maybeDisableAnimationsOf(this.context) ?? false;
      Scrollable.ensureVisible(
        context,
        alignment: 0.4,
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 300),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final reading = _reading;
    return PopScope(
      canPop: reading == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _closeRhyme();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFFBEAF0),
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    BigRoundButton(
                      icon: reading == null
                          ? Icons.home_rounded
                          : Icons.grid_view_rounded,
                      label: reading == null
                          ? l10n.homeButton
                          : l10n.rhymesTitle,
                      color: YakoColors.olive,
                      onPressed: () {
                        if (reading != null) return _closeRhyme();
                        _services.voice.stop();
                        Navigator.of(context).pop();
                      },
                    ),
                    Expanded(
                      child: Center(
                        child: FriendView(
                          Friend.mimi,
                          height: 110,
                          motion: _mimi,
                        ),
                      ),
                    ),
                    BigRoundButton(
                      icon: reading == null
                          ? Icons.volume_up_rounded
                          : Icons.replay_rounded,
                      label: reading == null
                          ? l10n.repeatButton
                          : l10n.playAgainButton,
                      color: YakoColors.terracotta,
                      onPressed: reading == null ? _askToPick : _readFromStart,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: switch ((_pack, reading)) {
                  (null, _) => const Center(
                    child: CircularProgressIndicator(color: rhymeColor),
                  ),
                  (_, final ReadAlong r) => _Reader(
                    reading: r,
                    lineKeys: _lineKeys,
                    onTapLine: _tapLine,
                  ),
                  (final RhymePack pack, null) => _RhymeCards(
                    rhymes: pack.rhymes,
                    onOpen: _open,
                  ),
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The rhymes to choose from: big cards with a picture and the title.
class _RhymeCards extends StatelessWidget {
  const _RhymeCards({required this.rhymes, required this.onOpen});

  final List<Rhyme> rhymes;
  final ValueChanged<Rhyme> onOpen;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.all(16),
    child: Wrap(
      alignment: WrapAlignment.center,
      spacing: 16,
      runSpacing: 16,
      children: [
        for (final rhyme in rhymes)
          RhymeCard(
            key: ValueKey('rhyme-${rhyme.id}'),
            rhyme: rhyme,
            onTap: () => onOpen(rhyme),
          ),
      ],
    ),
  );
}

class RhymeCard extends StatelessWidget {
  const RhymeCard({super.key, required this.rhyme, required this.onTap});

  final Rhyme rhyme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: rhyme.title,
    excludeSemantics: true,
    child: Material(
      color: Colors.white,
      elevation: 3,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () {
          AppServices.maybeOf(context)?.sounds.play(Sfx.tap);
          onTap();
        },
        child: SizedBox(
          width: 200,
          height: 210,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                Expanded(child: RhymePicture(rhyme.picture)),
                const SizedBox(height: 8),
                Text(
                  rhyme.title,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: YakoColors.ink,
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

/// A rhyme's picture, or a music note if it is missing.
class RhymePicture extends StatelessWidget {
  const RhymePicture(this.asset, {super.key});

  final String asset;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(16),
    child: Image.asset(
      asset,
      fit: BoxFit.contain,
      errorBuilder: (_, _, _) => const Center(
        child: Icon(Icons.music_note_rounded, size: 72, color: rhymeColor),
      ),
    ),
  );
}

/// The open rhyme: its picture, and every line, the current one lit.
class _Reader extends StatelessWidget {
  const _Reader({
    required this.reading,
    required this.lineKeys,
    required this.onTapLine,
  });

  final ReadAlong reading;
  final List<GlobalKey> lineKeys;
  final ValueChanged<int> onTapLine;

  @override
  Widget build(BuildContext context) {
    final rhyme = reading.rhyme;
    final lines = SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              rhyme.title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: rhymeColor,
              ),
            ),
          ),
          for (var i = 0; i < rhyme.lines.length; i++)
            RhymeLine(
              key: lineKeys.length > i ? lineKeys[i] : null,
              text: rhyme.lines[i],
              lit: reading.current == i,
              onTap: () => onTapLine(i),
            ),
        ],
      ),
    );
    final picture = Padding(
      padding: const EdgeInsets.all(12),
      child: RhymePicture(rhyme.picture),
    );
    return LayoutBuilder(
      builder: (context, box) => box.maxWidth > box.maxHeight
          ? Row(
              children: [
                Expanded(flex: 2, child: picture),
                Expanded(flex: 3, child: lines),
              ],
            )
          : Column(
              children: [
                SizedBox(height: box.maxHeight * 0.32, child: picture),
                Expanded(child: lines),
              ],
            ),
    );
  }
}

/// One line of the rhyme: a big target that reads the line when tapped.
class RhymeLine extends StatelessWidget {
  const RhymeLine({
    super.key,
    required this.text,
    required this.lit,
    required this.onTap,
  });

  final String text;
  final bool lit;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return Semantics(
      button: true,
      selected: lit,
      label: text,
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: AnimatedContainer(
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 250),
            constraints: const BoxConstraints(minHeight: minTouchTarget),
            alignment: AlignmentDirectional.centerStart,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: lit ? const Color(0xFFFFE08A) : Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: lit ? rhymeColor : const Color(0x22000000),
                width: lit ? 3 : 1,
              ),
            ),
            child: Text(
              text,
              style: TextStyle(
                fontSize: lit ? 28 : 24,
                height: 1.5,
                fontWeight: lit ? FontWeight.w800 : FontWeight.w500,
                color: YakoColors.ink,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
