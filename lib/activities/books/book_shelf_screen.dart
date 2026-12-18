import 'package:material_ui/material_ui.dart';

import '../../app/app_services.dart';
import '../../app/theme.dart';
import '../../audio/sounds.dart';
import '../../audio/voice.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../widgets/big_round_button.dart';
import '../../world/world.dart';
import 'book_pack.dart';
import 'book_reader_screen.dart';

/// The Story Tree's bookshelf: the covers of the picture books that exist in
/// the child's language. Tapping a cover opens the book.
class BookShelfScreen extends StatefulWidget {
  const BookShelfScreen({
    super.key,
    this.color = YakoColors.terracotta,
    this.shelf,
  });

  final Color color;

  /// Injected in tests; loaded from `assets/content/books/` otherwise.
  final BookShelf? shelf;

  @override
  State<BookShelfScreen> createState() => _BookShelfScreenState();
}

class _BookShelfScreenState extends State<BookShelfScreen> {
  BookShelf? _shelf;

  String get _lang => Localizations.localeOf(context).languageCode;

  @override
  void initState() {
    super.initState();
    _shelf = widget.shelf;
    if (_shelf == null) {
      BookShelf.load().then((s) {
        if (mounted) setState(() => _shelf = s);
      });
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _sayPick();
    });
  }

  void _sayPick() {
    final l10n = AppLocalizations.of(context);
    AppServices.of(context).voice.say(
      Utterance(
        l10n.booksPick,
        clips: ['assets/audio/$_lang/ui/booksPick.mp3'],
      ),
      language: _lang,
    );
  }

  Future<void> _open(Book book) async {
    final services = AppServices.of(context);
    services.sounds.play(Sfx.tap);
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BookReaderScreen(book: book, color: widget.color),
      ),
    );
    services.voice.stop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final books = _shelf?.booksIn(_lang);
    return Scaffold(
      backgroundColor: Color.lerp(YakoColors.sand, widget.color, 0.12),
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
                      l10n.booksPick,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 28),
                    ),
                  ),
                  BigRoundButton(
                    icon: Icons.volume_up_rounded,
                    label: l10n.repeatButton,
                    color: YakoColors.terracotta,
                    onPressed: _sayPick,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Expanded(
                child: books == null
                    ? const Center(child: CircularProgressIndicator())
                    : GridView.extent(
                        maxCrossAxisExtent: 240,
                        mainAxisSpacing: 16,
                        crossAxisSpacing: 16,
                        childAspectRatio: 0.8,
                        children: [for (final book in books) _cover(book)],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cover(Book book) {
    final title = book.texts[_lang]!.title;
    return Semantics(
      button: true,
      label: title,
      child: Material(
        color: Colors.white,
        elevation: 4,
        borderRadius: BorderRadius.circular(24),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: ValueKey('book_${book.id}'),
          onTap: () => _open(book),
          child: Column(
            children: [
              Expanded(
                child: Image.asset(
                  book.cover,
                  fit: BoxFit.cover,
                  width: double.infinity,
                  excludeFromSemantics: true,
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8),
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 18),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The Story Tree's "Picture books" activity.
ActivityEntry pictureBooksActivity(Color color) => ActivityEntry(
  id: 'story_books',
  titleKey: 'booksTitle',
  title: (l10n) => l10n.booksTitle,
  picture: 'assets/pictures/books/i_like_to_read/01.jpg',
  icon: Icons.auto_stories_rounded,
  builder: (_) => BookShelfScreen(color: color),
);
