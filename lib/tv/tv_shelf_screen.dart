import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app/app_services.dart';
import '../app/theme.dart';
import '../audio/sounds.dart';
import '../l10n/generated/app_localizations.dart';
import '../widgets/big_round_button.dart';
import '../widgets/yako_image.dart';
import 'tv_library.dart';
import 'tv_player_screen.dart';
import 'tv_strings.dart';
import 'tv_time.dart';
import 'tv_video_picture.dart';

/// Yako TV: big pictures of the videos on this device. Tapping one plays it.
/// Once today's TV time is up Yako suggests a game instead.
class TvShelfScreen extends StatefulWidget {
  const TvShelfScreen({super.key});

  @override
  State<TvShelfScreen> createState() => _TvShelfScreenState();
}

class _TvShelfScreenState extends State<TvShelfScreen> {
  TvTime? _time;
  bool _ready = false;

  /// The logo opens the first video of a visit, not every one.
  bool _introShown = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_time != null) return;
    final services = AppServices.of(context);
    _time = TvTime(services.db, services.settings);
    unawaited(_load());
  }

  Future<void> _load() async {
    await _time!.load();
    if (!mounted) return;
    setState(() => _ready = true);
    _speak();
  }

  @override
  void dispose() {
    _time?.dispose();
    super.dispose();
  }

  void _speak() {
    final l10n = AppLocalizations.of(context);
    unawaited(
      _time!.isTimeUp
          ? sayTvLine(context, l10n.tvTimeUp, 'tvTimeUp')
          : sayTvLine(context, l10n.tvPick, 'tvPick'),
    );
  }

  Future<void> _play(TvVideo video) async {
    final services = AppServices.of(context);
    services.sounds.play(Sfx.tap);
    await services.voice.stop();
    if (!mounted) return;
    final intro = !_introShown;
    _introShown = true;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            TvPlayerScreen(video: video, time: _time!, intro: intro),
      ),
    );
    if (mounted && _time!.isTimeUp) _speak();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final library = AppServices.of(context).tv;
    return Scaffold(
      backgroundColor: const Color(0xFFDCEBF2),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              Row(
                children: [
                  BigRoundButton(
                    icon: Icons.home_rounded,
                    label: l10n.homeButton,
                    color: YakoColors.olive,
                    onPressed: () {
                      AppServices.of(context).voice.stop();
                      Navigator.of(context).pop();
                    },
                  ),
                  Expanded(
                    child: Text(
                      l10n.tvTitle,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 28),
                    ),
                  ),
                  BigRoundButton(
                    icon: Icons.volume_up_rounded,
                    label: l10n.repeatButton,
                    color: YakoColors.terracotta,
                    onPressed: _speak,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Expanded(
                child: !_ready
                    ? const SizedBox.shrink()
                    : ListenableBuilder(
                        listenable: Listenable.merge([_time, library]),
                        builder: (context, _) => _time!.isTimeUp
                            ? _timeUp(l10n)
                            : _shelf(library.shelf),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _timeUp(AppLocalizations l10n) => Center(
    child: Semantics(
      label: l10n.tvTimeUp,
      child: const FittedBox(child: YakoImage(YakoPose.waving, height: 320)),
    ),
  );

  Widget _shelf(List<TvVideo> videos) => GridView.extent(
    maxCrossAxisExtent: 340,
    mainAxisSpacing: 20,
    crossAxisSpacing: 20,
    childAspectRatio: 1.3,
    padding: const EdgeInsets.all(4),
    children: [for (final video in videos) _tile(video)],
  );

  Widget _tile(TvVideo video) {
    final title = video.titleIn(Localizations.localeOf(context).languageCode);
    return Semantics(
      button: true,
      label: title,
      excludeSemantics: true,
      child: Material(
        color: const Color(0xFF263B5E),
        elevation: 4,
        borderRadius: BorderRadius.circular(28),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: ValueKey('tv_${video.id}'),
          onTap: () => _play(video),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
            child: Column(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: SizedBox(
                      width: double.infinity,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          TvVideoPicture(video),
                          const Center(
                            child: Icon(
                              Icons.play_circle_fill_rounded,
                              size: 72,
                              color: Colors.white70,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 18, color: Colors.white),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
