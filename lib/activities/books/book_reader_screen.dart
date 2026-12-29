import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app/app_services.dart';
import '../../app/theme.dart';
import '../../audio/sounds.dart';
import '../../audio/voice.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../rewards/celebration.dart';
import '../../widgets/big_round_button.dart';
import '../story/story_screen.dart' show pageSlideFrom;
import 'book_pack.dart';

/// The picture-book template: one big picture and one short text per page,
/// read aloud. Big arrows turn the pages freely (no task to finish first);
/// they and the page slide follow the reading direction, so they mirror in
/// Arabic. The last page names the book's writer, illustrator, translator
/// and licence.
class BookReaderScreen extends StatefulWidget {
  const BookReaderScreen({
    super.key,
    required this.book,
    this.color = YakoColors.terracotta,
  });

  final Book book;
  final Color color;

  @override
  State<BookReaderScreen> createState() => _BookReaderScreenState();
}

class _BookReaderScreenState extends State<BookReaderScreen> {
  late final BookCursor _cursor = BookCursor(widget.book);
  int _shownPage = 0;
  bool _turnedForward = true;
  bool _finished = false;

  AppServices get _services => AppServices.of(context);
  String get _lang => Localizations.localeOf(context).languageCode;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      for (final asset in widget.book.assets) {
        unawaited(
          precacheImage(AssetImage(asset), context, onError: (_, _) {}),
        );
      }
      _readPage();
    });
  }

  String get _pageText => _cursor.textIn(_lang);

  /// Reads the page aloud.
  void _readPage() {
    final text = _pageText;
    final clip = _cursor.clipIn(_lang);
    if (!_cursor.isLastPage) {
      _services.voice.say(Utterance(text, clips: [clip]), language: _lang);
      return;
    }
    final l10n = AppLocalizations.of(context);
    _services.voice.say(
      Utterance(
        '$text ${l10n.storyTheEnd}',
        clips: [clip, 'assets/audio/$_lang/ui/storyTheEnd.mp3'],
      ),
      language: _lang,
    );
    if (!_finished) {
      _finished = true;
      unawaited(celebrateFinish(context));
    }
  }

  void _forward() {
    _services.sounds.play(Sfx.tap);
    if (_cursor.next()) {
      setState(() {});
      _readPage();
    }
  }

  void _backward() {
    _services.sounds.play(Sfx.tap);
    if (_cursor.back()) {
      setState(() {});
      _readPage();
    }
  }

  void _again() {
    _services.sounds.play(Sfx.tap);
    setState(_cursor.restart);
    _readPage();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: Color.lerp(YakoColors.sand, widget.color, 0.1),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              _topBar(l10n),
              const SizedBox(height: 10),
              Expanded(child: _pageView(l10n)),
              const SizedBox(height: 10),
              _bottomBar(l10n),
            ],
          ),
        ),
      ),
    );
  }

  Widget _topBar(AppLocalizations l10n) {
    return Row(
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
          child: Text(
            widget.book.texts[_lang]!.title,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 22,
              color: widget.color,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        BigRoundButton(
          icon: Icons.volume_up_rounded,
          label: l10n.repeatButton,
          color: YakoColors.terracotta,
          onPressed: _readPage,
        ),
      ],
    );
  }

  Widget _pageView(AppLocalizations l10n) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_cursor.index != _shownPage) {
      _turnedForward = _cursor.index > _shownPage;
      _shownPage = _cursor.index;
    }
    final current = ValueKey('bookPage${_cursor.index}');
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final from = pageSlideFrom(forward: _turnedForward, rtl: rtl);
    return ClipRRect(
      borderRadius: BorderRadius.circular(32),
      child: AnimatedSwitcher(
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 450),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, animation) {
          final incoming = child.key == current;
          return SlideTransition(
            position: Tween<Offset>(
              begin: Offset(incoming ? from : -from, 0),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          );
        },
        child: ColoredBox(
          key: current,
          color: Colors.white,
          child: LayoutBuilder(
            builder: (context, c) =>
                _page(l10n, wide: c.maxWidth > c.maxHeight * 1.3),
          ),
        ),
      ),
    );
  }

  Widget _page(AppLocalizations l10n, {required bool wide}) {
    final picture = Padding(
      padding: const EdgeInsets.all(12),
      child: GestureDetector(
        onTap: _readPage,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Image.asset(
            _cursor.picture,
            key: ValueKey(_cursor.picture),
            fit: BoxFit.contain,
            excludeFromSemantics: true,
          ),
        ),
      ),
    );
    final words = Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Flexible(
            child: SingleChildScrollView(
              child: GestureDetector(
                onTap: _readPage,
                child: Text(
                  _pageText,
                  key: const ValueKey('bookText'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: _cursor.isCover ? 34 : 28,
                    height: 1.5,
                    fontWeight: _cursor.isCover ? FontWeight.bold : null,
                  ),
                ),
              ),
            ),
          ),
          if (_cursor.isLastPage) ...[
            const SizedBox(height: 12),
            _credits(l10n),
          ],
        ],
      ),
    );
    if (wide) {
      return Row(
        children: [
          Expanded(flex: 3, child: picture),
          Expanded(flex: 2, child: words),
        ],
      );
    }
    return Column(
      children: [
        Expanded(flex: 3, child: picture),
        Expanded(flex: 2, child: words),
      ],
    );
  }

  /// The book's credit line, on its last page.
  Widget _credits(AppLocalizations l10n) {
    final text = widget.book.texts[_lang]!;
    final lines = [
      l10n.bookWrittenBy(text.author),
      l10n.bookIllustratedBy(text.illustrator),
      if (text.translator != null) l10n.bookTranslatedBy(text.translator!),
      l10n.bookLicence(widget.book.publisher, widget.book.licence),
    ];
    return Text(
      lines.join('\n'),
      key: const ValueKey('bookCredits'),
      textAlign: TextAlign.center,
      style: const TextStyle(fontSize: 14, color: Color(0xFF6B5B4B)),
    );
  }

  Widget _bottomBar(AppLocalizations l10n) {
    final Widget forward = _cursor.isLastPage
        ? BigRoundButton(
            icon: Icons.replay_rounded,
            label: l10n.playAgainButton,
            color: YakoColors.terracotta,
            size: 96,
            onPressed: _again,
          )
        : BigRoundButton(
            // Arrow icons follow the reading direction (mirrored in Arabic).
            icon: Icons.arrow_forward_rounded,
            label: l10n.nextButton,
            color: widget.color,
            size: 96,
            onPressed: _forward,
          );
    return Row(
      children: [
        if (_cursor.isFirstPage)
          const SizedBox.square(dimension: 96)
        else
          BigRoundButton(
            icon: Icons.arrow_back_rounded,
            label: l10n.backButton,
            color: YakoColors.sea,
            size: 96,
            onPressed: _backward,
          ),
        Expanded(
          child: ExcludeSemantics(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < _cursor.pageCount; i++)
                    Container(
                      width: i == _cursor.index ? 22 : 14,
                      height: 14,
                      margin: const EdgeInsets.symmetric(horizontal: 5),
                      decoration: BoxDecoration(
                        color: i <= _cursor.index
                            ? widget.color
                            : const Color(0x33000000),
                        borderRadius: BorderRadius.circular(7),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        forward,
      ],
    );
  }
}
