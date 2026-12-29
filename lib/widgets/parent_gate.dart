import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';
import '../parent/parent_challenge_dialog.dart';

/// Parent gate, in two steps from the plan: press and hold for
/// [holdDuration], then answer an addition written in words. Too long and too
/// wordy for a child, easy for an adult.
class ParentGateButton extends StatefulWidget {
  const ParentGateButton({
    super.key,
    required this.hint,
    required this.onUnlocked,
    this.holdDuration = const Duration(seconds: 3),
    this.random,
  });

  final String hint;
  final VoidCallback onUnlocked;
  final Duration holdDuration;

  /// Picks the maths question; tests pass a seeded one.
  final Random? random;

  @override
  State<ParentGateButton> createState() => _ParentGateButtonState();
}

class _ParentGateButtonState extends State<ParentGateButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _progress = AnimationController(
    vsync: this,
    duration: widget.holdDuration,
  )..addStatusListener(_onStatus);

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) {
      _progress.reset();
      unawaited(_askChallenge());
    }
  }

  Future<void> _askChallenge() async {
    final passed = await showParentChallenge(context, random: widget.random);
    if (passed && mounted) widget.onUnlocked();
  }

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  void _start() => unawaited(_progress.forward(from: 0));

  void _cancel() {
    if (_progress.isAnimating) _progress.reverse();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: widget.hint,
      child: Tooltip(
        message: widget.hint,
        child: Listener(
          onPointerDown: (_) => _start(),
          onPointerUp: (_) => _cancel(),
          onPointerCancel: (_) => _cancel(),
          child: SizedBox.square(
            dimension: 72,
            child: AnimatedBuilder(
              animation: _progress,
              builder: (context, child) => Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox.square(
                    dimension: 60,
                    child: CircularProgressIndicator(
                      value: _progress.value,
                      strokeWidth: 4,
                      color: YakoColors.terracotta,
                      backgroundColor: Colors.black12,
                    ),
                  ),
                  child!,
                ],
              ),
              child: const Icon(
                Icons.lock_outline_rounded,
                size: 32,
                color: Colors.black54,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
