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
    this.width = size,
    required this.child,
  });

  /// For a row of small icons that belong together, such as the actions under
  /// a reply: full height, but close to each other. With a screen reader on
  /// they get the full width too.
  TapTarget.inRow(
    BuildContext context, {
    super.key,
    required this.child,
  })  : alignment = Alignment.centerLeft,
        width = MediaQuery.accessibleNavigationOf(context) ? size : 32;

  static const double size = 48;

  final Alignment alignment;
  final double width;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
        container: true,
        child: _TapTargetBox(alignment: alignment, width: width, child: child),
      );
}

class _TapTargetBox extends SingleChildRenderObjectWidget {
  const _TapTargetBox({
    required this.alignment,
    required this.width,
    super.child,
  });

  final Alignment alignment;
  final double width;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderTapTargetBox(alignment, width);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderTapTargetBox renderObject,
  ) =>
      renderObject
        ..alignment = alignment
        ..width = width;
}

class _RenderTapTargetBox extends RenderShiftedBox {
  _RenderTapTargetBox(this._alignment, this._width) : super(null);

  Alignment _alignment;
  set alignment(Alignment value) {
    if (value == _alignment) return;
    _alignment = value;
    markNeedsLayout();
  }

  double _width;
  set width(double value) {
    if (value == _width) return;
    _width = value;
    markNeedsLayout();
  }

  @override
  double computeMinIntrinsicWidth(double height) =>
      math.max(super.computeMinIntrinsicWidth(height), _width);

  @override
  double computeMaxIntrinsicWidth(double height) =>
      math.max(super.computeMaxIntrinsicWidth(height), _width);

  @override
  double computeMinIntrinsicHeight(double width) =>
      math.max(super.computeMinIntrinsicHeight(width), TapTarget.size);

  @override
  double computeMaxIntrinsicHeight(double width) =>
      math.max(super.computeMaxIntrinsicHeight(width), TapTarget.size);

  /// A minimum up to the target size is met by this box, not by the child.
  BoxConstraints _childConstraints(BoxConstraints constraints) =>
      constraints.copyWith(
        minWidth: constraints.minWidth <= _width ? 0 : null,
        minHeight: constraints.minHeight <= TapTarget.size ? 0 : null,
      );

  Size _sizeFor(BoxConstraints constraints, Size child) =>
      constraints.constrain(
        Size(
          math.max(child.width, _width),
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
