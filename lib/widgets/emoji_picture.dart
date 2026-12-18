import 'package:material_ui/material_ui.dart';

/// Folder of the bundled OpenMoji pictures (CC BY-SA 4.0, openmoji.org).
const openMojiFolder = 'assets/pictures/openmoji/';

/// Asset path of [emoji]'s OpenMoji picture: its code points in lower-case
/// hex joined by '-', without the variation selector U+FE0F
/// ("🐱" -> `1f431.png`, "☁️" -> `2601.png`).
String openMojiPath(String emoji) {
  final hex = emoji.runes
      .where((r) => r != 0xFE0F)
      .map((r) => r.toRadixString(16))
      .join('-');
  return '$openMojiFolder$hex.png';
}

/// An emoji drawn as its OpenMoji picture, so it looks the same on every
/// platform and works offline. Falls back to the emoji text if the picture
/// is missing.
class EmojiPicture extends StatelessWidget {
  const EmojiPicture(this.emoji, {super.key, this.size});

  final String emoji;

  /// Width and height; null fills the space the parent gives.
  final double? size;

  @override
  Widget build(BuildContext context) {
    final size = this.size;
    Widget text = FittedBox(
      child: Text(
        emoji,
        style: size == null ? null : TextStyle(fontSize: size * 0.8),
      ),
    );
    if (size != null) text = SizedBox.square(dimension: size, child: text);
    return Image.asset(
      openMojiPath(emoji),
      width: size,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: true,
      errorBuilder: (_, _, _) => text,
    );
  }
}
