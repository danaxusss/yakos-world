import 'package:material_ui/material_ui.dart';

import 'tv_library.dart';

/// The picture of a video, or a colourful card when there is none.
class TvVideoPicture extends StatelessWidget {
  const TvVideoPicture(this.video, {super.key});

  final TvVideo video;

  static const List<Color> _colors = [
    Color(0xFF2B7A9B),
    Color(0xFFC94F6D),
    Color(0xFF4E9A8A),
    Color(0xFF6B5CA5),
    Color(0xFFE08A2E),
  ];

  @override
  Widget build(BuildContext context) {
    final card = ColoredBox(
      // The same video keeps its colour, so a child can recognise it.
      color:
          _colors[video.id.codeUnits.fold(0, (a, b) => a + b) % _colors.length],
      child: const Center(
        child: Icon(Icons.movie_rounded, size: 56, color: Colors.white),
      ),
    );
    final image = switch (video) {
      IncludedVideo(:final picture) => AssetImage(picture),
      AddedVideo(:final thumbnail?) => MemoryImage(thumbnail),
      AddedVideo() => null,
    };
    if (image == null) return card;
    return Image(
      image: image as ImageProvider,
      fit: BoxFit.cover,
      gaplessPlayback: true,
      excludeFromSemantics: true,
      errorBuilder: (_, _, _) => card,
    );
  }
}
