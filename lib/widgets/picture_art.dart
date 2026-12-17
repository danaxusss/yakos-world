import 'package:material_ui/material_ui.dart';

/// Path of a picture-card illustration drawn by tools/art/make_pictures.py.
String picturePath(String group, String name) =>
    'assets/pictures/$group/$name.png';

/// A picture-card illustration. Falls back to an icon if the picture is
/// missing, so a new content item never shows an empty card.
class PictureArt extends StatelessWidget {
  const PictureArt(
    this.asset, {
    super.key,
    required this.size,
    this.fallback = Icons.help_rounded,
    this.fallbackColor,
  });

  final String? asset;
  final double size;
  final IconData fallback;
  final Color? fallbackColor;

  @override
  Widget build(BuildContext context) {
    final icon = Icon(fallback, size: size * 0.8, color: fallbackColor);
    final path = asset;
    if (path == null) return SizedBox.square(dimension: size, child: icon);
    return Image.asset(
      path,
      width: size,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: true,
      errorBuilder: (context, error, stack) =>
          SizedBox.square(dimension: size, child: icon),
    );
  }
}
