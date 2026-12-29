import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app/app_services.dart';
import '../../app/theme.dart';
import '../../audio/voice.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../widgets/big_round_button.dart';
import '../../widgets/picture_art.dart';
import '../../widgets/yako_image.dart';
import 'song_box_pack.dart';

/// Song box on Music Studio: big cards, one per song. Tap a card to hear the
/// song, tap it again to stop. Free listening: nothing to get right or wrong.
class SongBoxScreen extends StatefulWidget {
  const SongBoxScreen({super.key, this.pack});

  /// For tests; loaded from assets when null.
  final SongBoxPack? pack;

  @override
  State<SongBoxScreen> createState() => _SongBoxScreenState();
}

class _SongBoxScreenState extends State<SongBoxScreen> {
  SongBoxPack? _pack;
  String? _playing;
  bool _greeted = false;

  AppServices get _services => AppServices.of(context);
  String get _lang => Localizations.localeOf(context).languageCode;

  @override
  void initState() {
    super.initState();
    if (widget.pack != null) {
      _pack = widget.pack;
    } else {
      SongBoxPack.load().then((pack) {
        if (mounted) setState(() => _pack = pack);
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_greeted) {
      _greeted = true;
      scheduleMicrotask(_sayInstruction);
    }
  }

  void _sayInstruction() {
    if (!mounted) return;
    setState(() => _playing = null);
    final l10n = AppLocalizations.of(context);
    _services.voice.say(
      Utterance(
        l10n.songBoxInstruction,
        clips: ['assets/audio/$_lang/ui/songBoxInstruction.mp3'],
      ),
      language: _lang,
    );
  }

  Future<void> _onTap(SongItem song) async {
    final voice = _services.voice;
    if (_playing == song.id) {
      setState(() => _playing = null);
      await voice.stop();
      return;
    }
    setState(() => _playing = song.id);
    await voice.say(
      Utterance(song.title(_lang), clips: [song.clip]),
      language: song.language ?? _lang,
    );
    if (mounted && _playing == song.id) setState(() => _playing = null);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final pack = _pack;
    return Scaffold(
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
                        _playing == null
                            ? YakoPose.listening
                            : YakoPose.singing,
                        height: 130,
                      ),
                    ),
                  ),
                  BigRoundButton(
                    icon: Icons.volume_up_rounded,
                    label: l10n.repeatButton,
                    color: YakoColors.terracotta,
                    onPressed: () {
                      _services.voice.stop();
                      _sayInstruction();
                    },
                  ),
                ],
              ),
            ),
            Expanded(
              child: pack == null
                  ? const Center(child: CircularProgressIndicator())
                  : GridView.extent(
                      padding: const EdgeInsets.all(16),
                      maxCrossAxisExtent: 200,
                      mainAxisSpacing: 16,
                      crossAxisSpacing: 16,
                      children: [
                        for (final song in pack.forLanguage(_lang))
                          _SongCard(
                            song: song,
                            lang: _lang,
                            playing: _playing == song.id,
                            onTap: () => _onTap(song),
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

class _SongCard extends StatelessWidget {
  const _SongCard({
    required this.song,
    required this.lang,
    required this.playing,
    required this.onTap,
  });

  final SongItem song;
  final String lang;
  final bool playing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final title = song.title(lang);
    return Semantics(
      button: true,
      label: title,
      child: Material(
        color: song.color,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
          side: BorderSide(
            color: playing ? Colors.white : Colors.transparent,
            width: 6,
          ),
        ),
        elevation: playing ? 8 : 2,
        child: InkWell(
          key: ValueKey('song_${song.id}'),
          borderRadius: BorderRadius.circular(28),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Expanded(
                  child: ExcludeSemantics(
                    child: FittedBox(
                      child: AnimatedScale(
                        scale: playing ? 1.15 : 1,
                        duration: const Duration(milliseconds: 300),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            PictureArt(
                              song.picture,
                              size: 96,
                              fallback: Icons.queue_music_rounded,
                              fallbackColor: Colors.white,
                            ),
                            Icon(
                              playing
                                  ? Icons.stop_rounded
                                  : Icons.music_note_rounded,
                              color: Colors.white,
                              size: 40,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                ExcludeSemantics(
                  child: Text(
                    title,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
