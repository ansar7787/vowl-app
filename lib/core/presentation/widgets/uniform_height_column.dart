import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// A vertical column that gives every child identical width and the tallest
/// child's natural height, preventing text truncation or uneven card heights.
class UniformHeightColumn extends MultiChildRenderObjectWidget {
  /// Vertical gap inserted between adjacent children.
  final double spacing;

  /// Creates a [UniformHeightColumn] with equal-height children.
  const UniformHeightColumn({
    super.key,
    required this.spacing,
    required super.children,
  });

  @override
  RenderObject createRenderObject(BuildContext context) {
    return _RenderUniformHeightColumn(spacing: spacing);
  }

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    if (renderObject is _RenderUniformHeightColumn) {
      renderObject.spacing = spacing;
    }
  }
}

class _UniformHeightParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderUniformHeightColumn extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _UniformHeightParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _UniformHeightParentData> {
  double _spacing;

  _RenderUniformHeightColumn({required double spacing}) : _spacing = spacing;

  set spacing(double value) {
    if (_spacing == value) return;
    _spacing = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _UniformHeightParentData) {
      child.parentData = _UniformHeightParentData();
    }
  }

  double _resolveWidth(BoxConstraints constraints) {
    if (constraints.hasBoundedWidth) {
      return constraints.maxWidth;
    }
    var maxChildWidth = 0.0;
    var child = firstChild;
    while (child != null) {
      final w = child.getMaxIntrinsicWidth(double.infinity);
      if (w > maxChildWidth) {
        maxChildWidth = w;
      }
      child = childAfter(child);
    }
    return constraints.constrainWidth(maxChildWidth);
  }

  ({double uniformHeight, double totalHeight}) _measure(double maxWidth) {
    var uniformHeight = 0.0;
    var child = firstChild;
    while (child != null) {
      final dry = child.getDryLayout(BoxConstraints.tightFor(width: maxWidth));
      if (dry.height > uniformHeight) {
        uniformHeight = dry.height;
      }
      child = childAfter(child);
    }
    final count = childCount;
    final totalHeight = count == 0
        ? 0.0
        : (uniformHeight * count) + (_spacing * (count - 1));
    return (uniformHeight: uniformHeight, totalHeight: totalHeight);
  }

  @override
  double computeMinIntrinsicWidth(double height) {
    var width = 0.0;
    var child = firstChild;
    while (child != null) {
      final w = child.getMinIntrinsicWidth(height);
      if (w > width) width = w;
      child = childAfter(child);
    }
    return width;
  }

  @override
  double computeMaxIntrinsicWidth(double height) {
    var width = 0.0;
    var child = firstChild;
    while (child != null) {
      final w = child.getMaxIntrinsicWidth(height);
      if (w > width) width = w;
      child = childAfter(child);
    }
    return width;
  }

  @override
  double computeMinIntrinsicHeight(double width) {
    if (!width.isFinite) return 0.0;
    return _measure(width).totalHeight;
  }

  @override
  double computeMaxIntrinsicHeight(double width) {
    return computeMinIntrinsicHeight(width);
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final width = _resolveWidth(constraints);
    final metrics = _measure(width);
    return constraints.constrain(Size(width, metrics.totalHeight));
  }

  @override
  void performLayout() {
    final width = _resolveWidth(constraints);
    final metrics = _measure(width);
    final childConstraints = BoxConstraints.tightFor(
      width: width,
      height: metrics.uniformHeight,
    );

    var y = 0.0;
    var child = firstChild;
    while (child != null) {
      child.layout(childConstraints, parentUsesSize: true);
      (child.parentData! as _UniformHeightParentData).offset = Offset(0, y);
      y += metrics.uniformHeight + _spacing;
      child = childAfter(child);
    }

    size = constraints.constrain(Size(width, metrics.totalHeight));
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    return defaultHitTestChildren(result, position: position);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    defaultPaint(context, offset);
  }
}
