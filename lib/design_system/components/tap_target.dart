import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Gives a control that looks smaller a touch area of at least 48 x 48 dp.
///
/// The control keeps its look and sits at [alignment] in the area. A tap next
/// to it counts as a tap on it, and a screen reader sees one target of the
/// full size.
class TapTarget extends StatelessWidget {
  const TapTarget({
    super.key,
    this.alignment = Alignment.center,
    required this.child,
  });

  static const double size = 48;

  final Alignment alignment;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
        container: true,
        child: _TapTargetBox(alignment: alignment, child: child),
      );
}

class _TapTargetBox extends SingleChildRenderObjectWidget {
  const _TapTargetBox({required this.alignment, super.child});

  final Alignment alignment;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderTapTargetBox(alignment);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderTapTargetBox renderObject,
  ) =>
      renderObject.alignment = alignment;
}

class _RenderTapTargetBox extends RenderShiftedBox {
  _RenderTapTargetBox(this._alignment) : super(null);

  Alignment _alignment;
  set alignment(Alignment value) {
    if (value == _alignment) return;
    _alignment = value;
    markNeedsLayout();
  }

  @override
  double computeMinIntrinsicWidth(double height) =>
      math.max(super.computeMinIntrinsicWidth(height), TapTarget.size);

  @override
  double computeMaxIntrinsicWidth(double height) =>
      math.max(super.computeMaxIntrinsicWidth(height), TapTarget.size);

  @override
  double computeMinIntrinsicHeight(double width) =>
      math.max(super.computeMinIntrinsicHeight(width), TapTarget.size);

  @override
  double computeMaxIntrinsicHeight(double width) =>
      math.max(super.computeMaxIntrinsicHeight(width), TapTarget.size);

  /// A minimum up to the target size is met by this box, not by the child.
  BoxConstraints _childConstraints(BoxConstraints constraints) =>
      constraints.copyWith(
        minWidth: constraints.minWidth <= TapTarget.size ? 0 : null,
        minHeight: constraints.minHeight <= TapTarget.size ? 0 : null,
      );

  Size _sizeFor(BoxConstraints constraints, Size child) =>
      constraints.constrain(
        Size(
          math.max(child.width, TapTarget.size),
          math.max(child.height, TapTarget.size),
        ),
      );

  @override
  Size computeDryLayout(BoxConstraints constraints) => _sizeFor(
        constraints,
        child?.getDryLayout(_childConstraints(constraints)) ?? Size.zero,
      );

  @override
  void performLayout() {
    final child = this.child;
    if (child == null) {
      size = constraints.smallest;
      return;
    }
    child.layout(_childConstraints(constraints), parentUsesSize: true);
    size = _sizeFor(constraints, child.size);
    (child.parentData! as BoxParentData).offset =
        _alignment.alongOffset(size - child.size as Offset);
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (super.hitTest(result, position: position)) return true;
    final child = this.child;
    if (child == null || !size.contains(position)) return false;
    final center = child.size.center(Offset.zero);
    return result.addWithRawTransform(
      transform: MatrixUtils.forceToPoint(center),
      position: center,
      hitTest: (result, _) => child.hitTest(result, position: center),
    );
  }
}
