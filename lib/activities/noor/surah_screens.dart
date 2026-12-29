import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_services.dart';
import '../../app/theme.dart';
import '../../audio/voice.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../rewards/activity_scope.dart';
import '../../rewards/celebration.dart';
import '../../widgets/big_round_button.dart';
import '../../widgets/screen_fit.dart';
import '../../widgets/yako_image.dart';
import 'recitation_session.dart';
import 'surah_pack.dart';

/// Font for Quran text: KFGQPC Uthmanic Warsh, matching the source data.
const String quranFontFamily = 'KFGQPCWarsh';

/// Setting that keeps repeat-after-me `on` (default) or `off`.
const String repeatAfterMeKey = 'noor.repeatAfterMe';

/// Noor Garden green.
const Color noorGreen = Color(0xFF3E8E5E);

/// Tells whether a recitation clip has been recorded yet.
typedef ClipCheck = Future<bool> Function(String assetPath);

Future<bool> _clipInBundle(String assetPath) async {
  try {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    return manifest.listAssets().contains(assetPath);
  } catch (_) {
    return false;
  }
}

/// Short surahs: pick a surah, then listen and repeat ayah by ayah.
class SurahsScreen extends StatefulWidget {
  const SurahsScreen({super.key, this.pack, this.hasClip});

  /// Injected in tests; loaded from the assets otherwise.
  final SurahPack? pack;
  final ClipCheck? hasClip;

  @override
  State<SurahsScreen> createState() => _SurahsScreenState();
}

class _SurahsScreenState extends State<SurahsScreen> {
  SurahPack? _pack;
  Map<int, int> _listens = {};
  bool _greeted = false;

  AppServices get _services => AppServices.of(context);
  String get _lang => Localizations.localeOf(context).languageCode;

  @override
  void initState() {
    super.initState();
    final pack = widget.pack;
    if (pack != null) {
      _pack = pack;
    } else {
      SurahPack.load().then((p) {
        if (!mounted) return;
        setState(() => _pack = p);
        _loadProgress();
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_greeted) {
      _greeted = true;
      if (_pack != null) _loadProgress();
      _sayInstruction();
    }
  }

  Future<void> _loadProgress() async {
    final pack = _pack;
    if (pack == null) return;
    final profile = _services.settings.activeProfile?.id;
    final listens = <int, int>{};
    for (final s in pack.surahs) {
      final value = await _services.db.readSetting(
        SurahProgress.key(profile, s.number),
      );
      listens[s.number] = int.tryParse(value ?? '') ?? 0;
    }
    if (mounted) setState(() => _listens = listens);
  }

  void _sayInstruction() {
    final l10n = AppLocalizations.of(context);
    _services.voice.say(
      Utterance(
        l10n.noorSurahsInstruction,
        clips: ['assets/audio/$_lang/ui/noorSurahsInstruction.mp3'],
      ),
      language: _lang,
    );
  }

  Future<void> _open(Surah surah) async {
    final pack = _pack!;
    // The recitation is a new route, so carry the activity over: finishing
    // a surah earns this activity's sticker.
    final scope = ActivityScope.maybeOf(context);
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) {
          final screen = RecitationScreen(
            pack: pack,
            surah: surah,
            hasClip: widget.hasClip,
          );
          return scope == null
              ? screen
              : ActivityScope(
                  activityId: scope.activityId,
                  friend: scope.friend,
                  child: screen,
                );
        },
      ),
    );
    if (mounted) await _loadProgress();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final pack = _pack;
    return Scaffold(
      backgroundColor: Color.lerp(YakoColors.sand, noorGreen, 0.12),
      body: SafeArea(
        child: Column(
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
                      child: YakoImage(
                        YakoPose.listening,
                        height: isShortScreen(context) ? 88 : 150,
                      ),
                    ),
                  ),
                  BigRoundButton(
                    icon: Icons.volume_up_rounded,
                    label: l10n.repeatButton,
                    color: YakoColors.terracotta,
                    onPressed: _sayInstruction,
                  ),
                ],
              ),
            ),
            Expanded(
              child: pack == null
                  ? const Center(child: CircularProgressIndicator())
                  : LayoutBuilder(
                      builder: (context, box) {
                        // Narrower tiles on a phone held sideways, so every
                        // surah fits in one row and none is cut off.
                        const gap = 24.0;
                        final n = pack.surahs.length;
                        final fit =
                            (box.maxWidth - 2 * gap - (n - 1) * gap) / n - 1;
                        final width = fit < SurahTile.minWidth
                            ? SurahTile.maxWidth
                            : min(fit, SurahTile.maxWidth);
                        return Center(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.all(gap),
                            child: Wrap(
                              alignment: WrapAlignment.center,
                              spacing: gap,
                              runSpacing: gap,
                              children: [
                                for (final surah in pack.surahs)
                                  SurahTile(
                                    surah: surah,
                                    width: width,
                                    showTransliteration: _lang != 'ar',
                                    stars: SurahProgress.stars(
                                      _listens[surah.number] ?? 0,
                                    ),
                                    onTap: () => _open(surah),
                                  ),
                              ],
                            ),
                          ),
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

class SurahTile extends StatelessWidget {
  const SurahTile({
    super.key,
    required this.surah,
    required this.showTransliteration,
    required this.stars,
    required this.onTap,
    this.width = maxWidth,
  });

  static const double maxWidth = 220;

  /// Narrowest tile; the surah's name still fits.
  static const double minWidth = 160;

  final double width;
  final Surah surah;
  final bool showTransliteration;
  final int stars;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: surah.nameEn,
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        elevation: 4,
        child: InkWell(
          borderRadius: BorderRadius.circular(28),
          onTap: onTap,
          child: Container(
            width: width,
            constraints: const BoxConstraints(minHeight: 170),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: noorGreen, width: 5),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  surah.nameAr,
                  textDirection: TextDirection.rtl,
                  style: const TextStyle(
                    fontFamily: quranFontFamily,
                    fontSize: 40,
                    color: noorGreen,
                  ),
                ),
                if (showTransliteration)
                  Text(surah.nameEn, style: const TextStyle(fontSize: 18)),
                const SizedBox(height: 6),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < SurahProgress.maxStars; i++)
                      Icon(
                        Icons.star_rounded,
                        size: 26,
                        color: i < stars
                            ? const Color(0xFFD9A441)
                            : const Color(0x22000000),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Listen and repeat: the qari recites one ayah, then a recorded child says it
/// back or, without that clip, a quiet pause lets the listener repeat it. The
/// current ayah is highlighted.
class RecitationScreen extends StatefulWidget {
  const RecitationScreen({
    super.key,
    required this.pack,
    required this.surah,
    this.hasClip,
  });

  final SurahPack pack;
  final Surah surah;
  final ClipCheck? hasClip;

  @override
  State<RecitationScreen> createState() => _RecitationScreenState();
}

class _RecitationScreenState extends State<RecitationScreen> {
  late final RecitationSession _session = RecitationSession(widget.surah);
  int _generation = 0;
  bool? _hasRecitation;

  /// Repeat-after-me: on by default; off just listens to the reciter.
  bool _repeatAfterMe = true;

  /// True while the basmala before the first ayah is recited.
  bool _basmala = false;
  bool _settingRead = false;

  AppServices get _services => AppServices.of(context);
  String get _lang => Localizations.localeOf(context).languageCode;
  ClipCheck get _hasClip => widget.hasClip ?? _clipInBundle;

  @override
  void initState() {
    super.initState();
    _hasClip(widget.pack.ayahClip(widget.surah, widget.surah.ayat.first))
        .then((has) {
          if (mounted) setState(() => _hasRecitation = has);
        });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_settingRead) return;
    _settingRead = true;
    _services.db.readSetting(repeatAfterMeKey).then((value) {
      if (mounted && value == 'off') setState(() => _repeatAfterMe = false);
    });
  }

  /// Takes effect from the next line, so nothing is cut off mid-ayah.
  void _toggleRepeat() {
    setState(() => _repeatAfterMe = !_repeatAfterMe);
    unawaited(
      _services.db.writeSetting(
        repeatAfterMeKey,
        _repeatAfterMe ? 'on' : 'off',
      ),
    );
  }

  @override
  void dispose() {
    _generation++;
    super.dispose();
  }

  void _play({int? from}) {
    final generation = ++_generation;
    _services.voice.stop();
    setState(() {
      _session.play(from: from);
      // Tapping an ayah goes straight to it; the play button starts a surah
      // with its basmala.
      _basmala = from == null && _session.index == 0;
    });
    _run(generation);
  }

  void _pause() {
    _generation++;
    _services.voice.stop();
    setState(_session.pause);
  }

  /// Plays a recitation clip if it is recorded, and says whether it was.
  /// Quran is never read by text-to-speech: only recorded recitation.
  Future<bool> _recite(String clip, int generation) async {
    if (!await _hasClip(clip)) return false;
    if (mounted && generation == _generation) {
      await _services.voice.say(Utterance('', clips: [clip]), language: 'ar');
    }
    return true;
  }

  Future<void> _run(int generation) async {
    bool live() => mounted && generation == _generation;
    final pack = widget.pack;
    final surah = widget.surah;
    if (_basmala) {
      await _recite(pack.basmalaClip(surah), generation);
      if (!live()) return;
      if (_repeatAfterMe) {
        await _recite(pack.basmalaEchoClip(surah), generation);
        if (!live()) return;
      }
      setState(() => _basmala = false);
    }
    while (live() && _session.isPlaying) {
      final ayah = _session.current;
      var finished = false;
      if (_session.phase == RecitationPhase.listening) {
        if (!await _recite(pack.ayahClip(surah, ayah), generation)) {
          await Future<void>.delayed(_session.readAlongTime);
        }
        if (!live()) return;
        setState(() {
          _session.recited();
          if (!_repeatAfterMe) finished = _session.repeated();
        });
      } else {
        // A recorded child says the ayah back and the listener joins in;
        // without that clip, a quiet pause leaves room to repeat.
        if (!await _recite(pack.echoClip(surah, ayah), generation)) {
          await Future<void>.delayed(_session.repeatTime);
        }
        if (!live()) return;
        setState(() => finished = _session.repeated());
      }
      if (finished) await _celebrate();
    }
  }

  Future<void> _celebrate() async {
    final l10n = AppLocalizations.of(context);
    _services.voice.say(
      Utterance(
        l10n.noorSurahDone,
        clips: ['assets/audio/$_lang/ui/noorSurahDone.mp3'],
      ),
      language: _lang,
    );
    unawaited(celebrateFinish(context));
    final db = _services.db;
    final key = SurahProgress.key(
      _services.settings.activeProfile?.id,
      widget.surah.number,
    );
    final listens = int.tryParse(await db.readSetting(key) ?? '') ?? 0;
    await db.writeSetting(key, '${listens + 1}');
  }

  YakoPose get _yako => switch (_session.phase) {
    RecitationPhase.idle => YakoPose.readingQuran,
    RecitationPhase.listening => YakoPose.listening,
    RecitationPhase.repeating => YakoPose.happy,
    RecitationPhase.finished => YakoPose.jumping,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final playing = _session.isPlaying;
    return Scaffold(
      backgroundColor: Color.lerp(YakoColors.sand, noorGreen, 0.08),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  BigRoundButton(
                    icon: Icons.arrow_back_rounded,
                    label: l10n.backButton,
                    color: YakoColors.olive,
                    onPressed: () {
                      _pause();
                      Navigator.of(context).pop();
                    },
                  ),
                  Expanded(child: Center(child: YakoImage(_yako, height: 130))),
                  BigRoundButton(
                    icon: _repeatAfterMe
                        ? Icons.record_voice_over_rounded
                        : Icons.voice_over_off_rounded,
                    label: _repeatAfterMe
                        ? l10n.noorRepeatOn
                        : l10n.noorRepeatOff,
                    color: _repeatAfterMe ? YakoColors.terracotta : Colors.grey,
                    size: minTouchTarget,
                    onPressed: _toggleRepeat,
                  ),
                  const SizedBox(width: 12),
                  BigRoundButton(
                    icon: playing
                        ? Icons.pause_rounded
                        : (_session.isFinished
                              ? Icons.replay_rounded
                              : Icons.play_arrow_rounded),
                    label: playing ? l10n.pauseButton : l10n.playButton,
                    color: noorGreen,
                    onPressed: playing ? _pause : _play,
                  ),
                ],
              ),
            ),
            if (_hasRecitation == false)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text(
                  l10n.noorRecitationPending,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 14),
                ),
              ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                // Quran text is always right-to-left, whatever the app
                // language.
                child: Directionality(
                  textDirection: TextDirection.rtl,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < widget.surah.ayat.length; i++)
                        AyahView(
                          ayah: widget.surah.ayat[i],
                          highlighted:
                              _session.index == i &&
                              !_basmala &&
                              (playing || _session.isFinished),
                          repeating:
                              _session.index == i &&
                              _session.phase == RecitationPhase.repeating,
                          onTap: () => _play(from: i),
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

class AyahView extends StatelessWidget {
  const AyahView({
    super.key,
    required this.ayah,
    required this.highlighted,
    required this.repeating,
    required this.onTap,
  });

  final Ayah ayah;
  final bool highlighted;
  final bool repeating;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            constraints: const BoxConstraints(minHeight: minTouchTarget),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: highlighted
                  ? (repeating
                        ? const Color(0xFFFFF4D6)
                        : const Color(0xFFDDF0E3))
                  : Colors.white.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: highlighted ? noorGreen : Colors.transparent,
                width: 3,
              ),
            ),
            child: Text(
              ayah.text.trim(),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: quranFontFamily,
                fontSize: 34,
                height: 1.9,
                color: YakoColors.ink,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
