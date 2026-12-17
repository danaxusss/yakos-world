import 'package:material_ui/material_ui.dart';

/// Yako's poses and expressions from `assets/characters/yako/`.
///
/// Still images for now; a Rive file replaces them once the animator delivers
/// one.
enum YakoPose {
  waving('pose_waving'),
  jumping('pose_jumping'),
  clapping('pose_clapping'),
  pointing('pose_pointing'),
  listening('learning_listening'),
  counting('learning_counting'),
  reading('learning_reading'),
  happy('expression_happy'),
  thinking('expression_thinking'),
  curious('expression_curious'),
  laughing('expression_laughing'),
  proud('expression_proud');

  const YakoPose(this.file);
  final String file;

  String get assetPath => 'assets/characters/yako/$file.png';
}

class YakoImage extends StatelessWidget {
  const YakoImage(this.pose, {super.key, this.height = 200});

  final YakoPose pose;
  final double height;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      transitionBuilder: (child, animation) =>
          ScaleTransition(scale: animation, child: child),
      child: Image.asset(
        pose.assetPath,
        key: ValueKey(pose),
        height: height,
        fit: BoxFit.contain,
        excludeFromSemantics: true,
      ),
    );
  }
}
