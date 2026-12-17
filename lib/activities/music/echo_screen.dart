import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../app/app_services.dart';
import '../../app/theme.dart';
import '../../audio/tone_player.dart';
import '../../audio/voice.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../widgets/big_round_button.dart';
import '../../widgets/yako_image.dart';
import 'echo_session.dart';
import 'music_pad_screen.dart';
import 'sound_pad_pack.dart';
import '../../rewards/celebration.dart';

/// Copy the tune (ages 2–8): Yako plays a few notes on the xylophone, the
/// child plays them back. Toddlers see the next bar glow.
class EchoScreen extends StatefulWidget {
  const EchoScreen({super.key, this.random});

  final Random? random;

  @override
  State<EchoScreen> createState() => _EchoScreenState();
}

class _EchoScreenState extends State<EchoScreen> {
  static const Duration noteGap = Duration(milliseconds: 650);

  SoundPadPack? _pack;
  EchoSession? _session;
  late final TonePlayer _tones = createTonePlayer();
  final List<Timer> _timers = [];
  bool _listening = false;
  int? _playing;
  YakoPose _yako = YakoPose.listening;

  AppServices get _services => AppServices.of(context);
  String get _lang => Localizations.localeOf(context).languageCode;

  @override
  void initState() {
    super.initState();
    SoundPadPack.load().then((pack) {
      if (!mounted) return;
      _pack = pack;
      _start();
    });
  }

  @override
  void dispose() {
    _cancelTimers();
    _tones.dispose();
    super.dispose();
  }

  void _cancelTimers() {
    for (final t in _timers) {
      t.cancel();
    }
    _timers.clear();
  }

  void _later(Duration delay, VoidCallback action) {
    _timers.add(
      Timer(delay, () {
        if (mounted) action();
      }),
    );
  }

  void _say(String text, String key) => _services.voice.say(
    Utterance(text, clips: ['assets/audio/$_lang/ui/$key.mp3']),
    language: _lang,
  );

  List<SoundPadItem> get _bars =>
      _pack!.bars.take(_session!.level.bars).toList();

  void _start() {
    final band = _services.settings.ageBand;
    setState(() {
      _session = EchoSession(
        level: EchoLevel.forBand(band),
        errorless: band.errorless,
        random: widget.random,
      );
    });
    final l10n = AppLocalizations.of(context);
    _say(l10n.echoInstruction, 'echoInstruction');
    _playTune(delay: const Duration(milliseconds: 1800));
  }

  /// Yako plays the tune; taps wait until it is the child's turn.
  void _playTune({Duration delay = const Duration(milliseconds: 600)}) {
    _cancelTimers();
    final tune = _session!.tune;
    setState(() {
      _listening = true;
      _yako = YakoPose.listening;
    });
    for (var i = 0; i < tune.length; i++) {
      _later(delay + noteGap * i, () {
        final bar = _bars[tune[i]];
        _tones.play(bar.timbre, bar.note);
        setState(() => _playing = tune[i]);
      });
    }
    _later(delay + noteGap * tune.length, () {
      setState(() {
        _listening = false;
        _playing = null;
        _yako = YakoPose.curious;
      });
      _say(AppLocalizations.of(context).echoYourTurn, 'echoYourTurn');
    });
  }

  void _tap(SoundPadItem bar) {
    final session = _session!;
    _tones.play(bar.timbre, bar.note);
    if (_listening) return;
    final l10n = AppLocalizations.of(context);
    switch (session.tap(_bars.indexOf(bar))) {
      case EchoOutcome.good:
        setState(() => _yako = YakoPose.happy);
      case EchoOutcome.tuneDone:
        if (session.isFinished) {
          _say(l10n.celebration, 'celebration');
          unawaited(celebrateFinish(context));
          setState(() => _yako = YakoPose.jumping);
        } else {
          _say(l10n.praiseGreat, 'praiseGreat');
          setState(() => _yako = YakoPose.clapping);
          _playTune(delay: const Duration(milliseconds: 1600));
        }
      case EchoOutcome.listenAgain:
        _say(l10n.echoListenAgain, 'echoListenAgain');
        setState(() => _yako = YakoPose.thinking);
        _playTune(delay: const Duration(milliseconds: 1400));
      case EchoOutcome.explored:
        setState(() => _yako = YakoPose.happy);
      case EchoOutcome.ignored:
        break;
    }
  }

  Set<String> get _lit {
    final session = _session!;
    if (_playing != null) return {_bars[_playing!].id};
    // Toddler hint: the bar to tap next glows.
    if (!_listening && session.errorless && session.expected != null) {
      return {_bars[session.expected!].id};
    }
    return const {};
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
                          child: Center(child: YakoImage(_yako, height: 130)),
                        ),
                        BigRoundButton(
                          icon: session.isFinished
                              ? Icons.replay_rounded
                              : Icons.hearing_rounded,
                          label: session.isFinished
                              ? l10n.playAgainButton
                              : l10n.echoListenAgain,
                          color: YakoColors.terracotta,
                          onPressed: session.isFinished
                              ? _start
                              : () => _playTune(),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 32,
                        vertical: 16,
                      ),
                      child: Xylophone(
                        bars: _bars,
                        lit: _lit,
                        onTap: _tap,
                        labelOf: (i) => l10n.musicBarLabel(i + 1),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < session.totalRounds; i++)
                          Icon(
                            i < session.finishedRounds
                                ? Icons.music_note_rounded
                                : Icons.music_note_outlined,
                            size: 44,
                            color: const Color(0xFFC94F6D),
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
