import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:sofluffy_ui/base_components/touch_scope.dart';
import 'package:sofluffy_ui/themes/fluffy_density.dart';

/// Gives [child] an area a tap lands on of at least the
/// [FluffyDensity.minTarget] of the nearest [FluffyDensityScope], centred
/// on it.
///
/// Under a [TouchScope], [child] lays out and draws at its own size, as
/// for a pointer, and the scope hands it the taps around it. Without one,
/// it grows in layout to that square, with [child] in its middle.
///
/// A tap in the margin goes to [child], moved onto its middle on each axis
/// the tap is beside it, so a control with its own gestures, such as a
/// text field or a switch, takes it too. With [FluffyDensity.pointer],
/// [child] lays out alone, as without it. Parents that size their children
/// tightly, such as a row with a fixed extent, keep that size: give those
/// [FluffyDensity.extent].
class TouchTarget extends StatelessWidget {
  const TouchTarget({super.key, required this.child});

  final Widget child;

  /// The least a [TouchTarget] here takes in layout on each side:
  /// [FluffyDensity.minTarget] without a [TouchScope], and zero under one
  /// or for a pointer. For layouts that make room for grown targets, such
  /// as a tab's widest label.
  static double layoutSizeOf(BuildContext context) =>
      switch (TouchScope.maybeOf(context)) {
        null => context.fluffyDensity.minTarget,
        _ => 0,
      };

  @override
  Widget build(BuildContext context) {
    final minTarget = context.fluffyDensity.minTarget;
    if (minTarget <= 0) {
      return child;
    }

    return MinTouchSize(
      minSize: minTarget,
      scope: TouchScope.maybeOf(context),
      child: child,
    );
  }
}

/// Lays [child] out as its parent asks, and takes taps in at least
/// [minSize] on each side, with [child] in the middle.
///
/// Under a [scope], it keeps [child]'s size and the scope hands it the taps
/// around it. Without one, it takes at least [minSize] on each side its
/// parent allows. Either way, hits in the margin go to [child], moved onto
/// its middle on each axis they're beside it.
class MinTouchSize extends SingleChildRenderObjectWidget {
  const MinTouchSize({
    super.key,
    required this.minSize,
    this.scope,
    super.child,
  });

  final double minSize;

  /// The [TouchScope] that takes the taps around [child], if any.
  final TouchScopeTargets? scope;

  @override
  RenderMinTouchSize createRenderObject(BuildContext context) =>
      RenderMinTouchSize(minSize: minSize, scope: scope);

  @override
  void updateRenderObject(
    BuildContext context,
    RenderMinTouchSize renderObject,
  ) {
    renderObject
      ..minSize = minSize
      ..scope = scope;
  }
}

class RenderMinTouchSize extends RenderShiftedBox {
  RenderMinTouchSize({
    required double minSize,
    TouchScopeTargets? scope,
    RenderBox? child,
  }) : _minSize = minSize,
       _scope = scope,
       super(child);

  double _minSize;
  double get minSize => _minSize;
  set minSize(double value) {
    if (_minSize == value) {
      return;
    }
    _minSize = value;
    markNeedsLayout();
  }

  TouchScopeTargets? _scope;
  TouchScopeTargets? get scope => _scope;
  set scope(TouchScopeTargets? value) {
    if (identical(_scope, value)) {
      return;
    }

    if (attached) {
      _scope?.unregister(this);
      value?.register(this);
    }
    _scope = value;
    markNeedsLayout();
  }

  /// Whether a [TouchScope] takes the taps around [child], so this keeps
  /// [child]'s size.
  bool get isScoped => _scope != null;

  /// Where a tap lands on this, in its own coordinates: what it lays out,
  /// grown to [minSize] on each side around its middle.
  Rect get touchRect => Rect.fromCenter(
    center: size.center(Offset.zero),
    width: math.max(size.width, _minSize),
    height: math.max(size.height, _minSize),
  );

  /// [position], moved onto [child]'s middle on each axis it's beside it,
  /// so [child] takes it.
  Offset ontoChild(Offset position) {
    final child = this.child;
    if (child == null) {
      return position;
    }

    final parentData = child.parentData as BoxParentData;
    final childRect = parentData.offset & child.size;
    final isWithinWidth =
        position.dx >= childRect.left && position.dx < childRect.right;
    final isWithinHeight =
        position.dy >= childRect.top && position.dy < childRect.bottom;
    return Offset(
      switch (isWithinWidth) {
        true => position.dx,
        false => childRect.center.dx,
      },
      switch (isWithinHeight) {
        true => position.dy,
        false => childRect.center.dy,
      },
    );
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _scope?.register(this);
  }

  @override
  void detach() {
    _scope?.unregister(this);
    super.detach();
  }

  Size _grow(BoxConstraints constraints, Size childSize) {
    if (isScoped) {
      return childSize;
    }

    return constraints.constrain(
      Size(
        math.max(childSize.width, _minSize),
        math.max(childSize.height, _minSize),
      ),
    );
  }

  Size _sizeWithoutChild(BoxConstraints constraints) => switch (isScoped) {
    true => constraints.smallest,
    false => constraints.constrain(Size.square(_minSize)),
  };

  double _intrinsic(double childExtent) => switch (isScoped) {
    true => childExtent,
    false => math.max(childExtent, _minSize),
  };

  @override
  double computeMinIntrinsicWidth(double height) =>
      _intrinsic(super.computeMinIntrinsicWidth(height));

  @override
  double computeMaxIntrinsicWidth(double height) =>
      _intrinsic(super.computeMaxIntrinsicWidth(height));

  @override
  double computeMinIntrinsicHeight(double width) =>
      _intrinsic(super.computeMinIntrinsicHeight(width));

  @override
  double computeMaxIntrinsicHeight(double width) =>
      _intrinsic(super.computeMaxIntrinsicHeight(width));

  @override
  Size computeDryLayout(covariant BoxConstraints constraints) {
    final child = this.child;
    if (child == null) {
      return _sizeWithoutChild(constraints);
    }

    return _grow(constraints, child.getDryLayout(constraints));
  }

  @override
  double? computeDryBaseline(
    covariant BoxConstraints constraints,
    TextBaseline baseline,
  ) {
    final child = this.child;
    if (child == null) {
      return null;
    }

    final childSize = child.getDryLayout(constraints);
    final childBaseline = child.getDryBaseline(constraints, baseline);
    if (childBaseline == null) {
      return null;
    }

    final size = _grow(constraints, childSize);
    return childBaseline + (size.height - childSize.height) / 2;
  }

  @override
  void performLayout() {
    final child = this.child;
    if (child == null) {
      size = _sizeWithoutChild(constraints);
      return;
    }

    child.layout(constraints, parentUsesSize: true);
    size = _grow(constraints, child.size);
    final parentData = child.parentData as BoxParentData;
    parentData.offset = Offset(
      (size.width - child.size.width) / 2,
      (size.height - child.size.height) / 2,
    );
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (!size.contains(position)) {
      return false;
    }

    final child = this.child;
    if (child == null || child.size.isEmpty) {
      return false;
    }

    final parentData = child.parentData as BoxParentData;
    final isHit = _hitChild(
      result,
      child,
      parentData.offset,
      ontoChild(position),
    );
    if (isHit) {
      result.add(BoxHitTestEntry(this, position));
    }
    return isHit;
  }

  bool _hitChild(
    BoxHitTestResult result,
    RenderBox child,
    Offset offset,
    Offset position,
  ) => result.addWithPaintOffset(
    offset: offset,
    position: position,
    hitTest: (result, transformed) =>
        child.hitTest(result, position: transformed),
  );

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DoubleProperty('minSize', _minSize))
      ..add(FlagProperty('isScoped', value: isScoped, ifTrue: 'scoped'));
  }
}
