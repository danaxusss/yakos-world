import 'dart:math';

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

/// Makes a group of cards as big as the free space allows, up to [maxScale]
/// times their own size, so games use a tablet or computer screen instead of
/// leaving small cards in a sea of empty space. A group too big for the space
/// shrinks to fit, so nothing is ever cut off.
///
/// A [Wrap] inside is tried at several widths, and the number of cards a row
/// that gives the biggest cards wins.
class GrowToFit extends StatelessWidget {
  const GrowToFit({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
    this.maxScale = 1.8,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double maxScale;

  @override
  Widget build(BuildContext context) => Padding(
    padding: padding,
    child: _BestFit(maxScale: maxScale, rearrange: child is Wrap, child: child),
  );
}

class _BestFit extends SingleChildRenderObjectWidget {
  const _BestFit({
    required this.maxScale,
    required this.rearrange,
    required super.child,
  });

  final double maxScale;

  /// Whether other widths may be tried: only a [Wrap] fills any width.
  final bool rearrange;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderBestFit(maxScale, rearrange);

  @override
  void updateRenderObject(BuildContext context, _RenderBestFit renderObject) =>
      renderObject
        ..maxScale = maxScale
        ..rearrange = rearrange;
}

class _RenderBestFit extends RenderProxyBox {
  _RenderBestFit(this._maxScale, this._rearrange);

  bool _rearrange;
  set rearrange(bool value) {
    if (value == _rearrange) return;
    _rearrange = value;
    markNeedsLayout();
  }

  double _maxScale;
  set maxScale(double value) {
    if (value == _maxScale) return;
    _maxScale = value;
    markNeedsLayout();
  }

  /// Widths to try, as parts of the free width.
  static const List<double> _widths = [1, 0.4, 0.55, 0.75, 1.35, 1.8, 2.4, 3.2];

  double _scale = 1;

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.biggest;

  @override
  void performLayout() {
    size = constraints.biggest;
    final child = this.child;
    if (child == null || size.isEmpty) {
      child?.layout(const BoxConstraints());
      _scale = 1;
      return;
    }
    BoxConstraints atWidth(double part) =>
        BoxConstraints(maxWidth: size.width * part);
    var best = 1.0;
    _scale = 0;
    for (final part in _rearrange ? _widths : const [1.0]) {
      child.layout(atWidth(part), parentUsesSize: true);
      final own = child.size;
      if (own.isEmpty) continue;
      final scale = min(
        _maxScale,
        min(size.width / own.width, size.height / own.height),
      );
      // Only a clearly better fit wins over the natural one.
      if (scale > _scale * 1.03) {
        _scale = scale;
        best = part;
      }
    }
    if (_scale == 0) _scale = 1;
    child.layout(atWidth(best), parentUsesSize: true);
  }

  Matrix4 get _transform {
    final own = child!.size * _scale;
    return Matrix4.translationValues(
      (size.width - own.width) / 2,
      (size.height - own.height) / 2,
      0,
    )..scaleByDouble(_scale, _scale, 1, 1);
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) =>
      transform.multiply(_transform);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      child != null &&
      result.addWithPaintTransform(
        transform: _transform,
        position: position,
        hitTest: (result, position) =>
            child!.hitTest(result, position: position),
      );

  @override
  void paint(PaintingContext context, Offset offset) {
    if (child == null || size.isEmpty) return;
    layer = context.pushTransform(
      needsCompositing,
      offset,
      _transform,
      super.paint,
      oldLayer: layer is TransformLayer ? layer! as TransformLayer : null,
    );
  }
}
