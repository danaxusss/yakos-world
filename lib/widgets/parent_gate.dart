import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';

/// Parent gate: press and hold for [holdDuration] to continue. Too long for a
/// toddler's tap, easy for an adult. A maths question follows in a later step
/// of the plan.
class ParentGateButton extends StatefulWidget {
  const ParentGateButton({
    super.key,
    required this.hint,
    required this.onUnlocked,
    this.holdDuration = const Duration(seconds: 3),
  });

  final String hint;
  final VoidCallback onUnlocked;
  final Duration holdDuration;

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
      widget.onUnlocked();
    }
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
            dimension: 56,
            child: AnimatedBuilder(
              animation: _progress,
              builder: (context, child) => Stack(
                alignment: Alignment.center,
                children: [
                  CircularProgressIndicator(
                    value: _progress.value,
                    strokeWidth: 4,
                    color: YakoColors.terracotta,
                    backgroundColor: Colors.black12,
                  ),
                  child!,
                ],
              ),
              child: const Icon(Icons.lock_outline, color: Colors.black45),
            ),
          ),
        ),
      ),
    );
  }
}
