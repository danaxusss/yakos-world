import 'package:material_ui/material_ui.dart';

import '../app/app_services.dart';
import '../app/theme.dart';
import '../audio/voice.dart';
import '../characters/friends.dart';
import '../l10n/generated/app_localizations.dart';
import '../widgets/big_round_button.dart';
import '../world/world.dart';
import 'sticker_book.dart';
import 'stickers.dart';

/// The child's sticker book: one row per island, under the island's name
/// and led by its friend. Earned
/// stickers are in colour with their stars; the others wait in grey.
class StickerBookScreen extends StatefulWidget {
  const StickerBookScreen({super.key, this.islands});

  /// Islands to show; defaults to the world's islands the child can visit.
  final List<Island>? islands;

  @override
  State<StickerBookScreen> createState() => _StickerBookScreenState();
}

class _StickerBookScreenState extends State<StickerBookScreen> {
  StickerBook? _book;
  bool _loading = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loading) return;
    _loading = true;
    final services = AppServices.of(context);
    final l10n = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    services.voice.say(
      Utterance(
        l10n.stickerBookIntro,
        clips: ['assets/audio/$lang/ui/stickerBookIntro.mp3'],
      ),
      language: lang,
    );
    StickerBook.load(services.db, services.settings.activeProfile?.id).then((
      book,
    ) {
      if (mounted) setState(() => _book = book);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final services = AppServices.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final book = _book;
    final islands =
        widget.islands ??
        [
          for (final island in worldIslands)
            if (island.isOpen &&
                (island.id != 'noor' || services.settings.parent.noorGarden))
              island,
        ];
    return Scaffold(
      backgroundColor: const Color(0xFFFFF4DC),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  BigRoundButton(
                    icon: Icons.home_rounded,
                    label: l10n.homeButton,
                    color: YakoColors.olive,
                    onPressed: () {
                      services.voice.stop();
                      Navigator.of(context).pop();
                    },
                  ),
                  const Spacer(),
                  const Icon(
                    Icons.auto_stories_rounded,
                    size: 64,
                    color: YakoColors.terracotta,
                  ),
                  const SizedBox(width: 12),
                  if (book != null)
                    Text(
                      '${book.total}',
                      style: const TextStyle(
                        fontSize: 40,
                        fontWeight: FontWeight.w700,
                        color: YakoColors.terracotta,
                      ),
                    ),
                  const Spacer(),
                  const SizedBox(width: 88),
                ],
              ),
            ),
            Expanded(
              child: book == null
                  ? const Center(child: CircularProgressIndicator())
                  : ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        for (final island in islands)
                          _IslandPage(
                            island: island,
                            book: book,
                            language: lang,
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

class _IslandPage extends StatelessWidget {
  const _IslandPage({
    required this.island,
    required this.book,
    required this.language,
  });

  final Island island;
  final StickerBook book;
  final String language;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Color.lerp(Colors.white, island.color, 0.12),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: island.color, width: 3),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // The island's name, so a parent (and later the child) can tell
          // the rows apart even where two islands share a friend.
          Semantics(
            header: true,
            child: Container(
              margin: const EdgeInsetsDirectional.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(
                color: island.color,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                island.name(l10n),
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  shadows: [Shadow(color: Color(0x66000000), blurRadius: 3)],
                ),
              ),
            ),
          ),
          Row(
            children: [
              ExcludeSemantics(child: FriendView(island.friend, height: 110)),
              const SizedBox(width: 12),
              Expanded(
                child: Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (final activity in island.activities)
                      if (activity.isFor(language))
                        Semantics(
                          label: activity.title(l10n),
                          child: StickerBadge(
                            activity: activity,
                            color: island.color,
                            size: 96,
                            locked: !book.has(activity.id),
                            stars: book.stars(activity.id),
                          ),
                        ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
