import 'package:material_ui/material_ui.dart';

/// Picture avatars: a child who cannot read finds their own by its picture.
const List<(IconData, Color)> avatars = [
  (Icons.pets_rounded, Color(0xFFC8643B)),
  (Icons.star_rounded, Color(0xFFD9A441)),
  (Icons.local_florist_rounded, Color(0xFF7A8B3C)),
  (Icons.sailing_rounded, Color(0xFF2B7A9B)),
  (Icons.wb_sunny_rounded, Color(0xFFE08A2E)),
  (Icons.rocket_launch_rounded, Color(0xFF6B5CA5)),
  (Icons.favorite_rounded, Color(0xFFC94F6D)),
  (Icons.cruelty_free_rounded, Color(0xFF4E9A8A)),
];

class AvatarCircle extends StatelessWidget {
  const AvatarCircle(this.index, {super.key, this.size = 72});

  final int index;
  final double size;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = avatars[index % avatars.length];
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: Icon(icon, color: Colors.white, size: size * 0.55),
    );
  }
}
