import 'package:flutter/rendering.dart';
import 'package:sofluffy_ui/base_components/touch_region.dart';
import 'package:sofluffy_ui/base_components/touch_scope.dart';
import 'package:sofluffy_ui/base_components/touch_scope_priority.dart';
import 'package:sofluffy_ui/base_components/touch_target.dart';

/// What [TouchScope] lays out: its child, hit-tested so a tap in a
/// target's margin reaches that target.
///
/// Rects come from the render tree at each hit test, so transforms and
/// scrolling are always current, and nothing runs while painting.
class RenderTouchScope extends RenderProxyBox {
  RenderTouchScope({
    required TouchScopeTargets targets,
    TouchScopePriorityScopes? priority,
    RenderBox? child,
  }) : _targets = targets,
       _priority = priority,
       super(child);

  /// How far a box may miss holding a target and still count as holding
  /// it, for rounding in transforms.
  static const _tolerance = 0.5;

  TouchScopeTargets _targets;
  TouchScopeTargets get targets => _targets;
  set targets(TouchScopeTargets value) {
    if (identical(_targets, value)) {
      return;
    }
    _targets = value;
  }

  TouchScopePriorityScopes? _priority;
  TouchScopePriorityScopes? get priority => _priority;
  set priority(TouchScopePriorityScopes? value) {
    if (identical(_priority, value)) {
      return;
    }

    if (attached) {
      _priority?.unregister(this);
      value?.register(this);
    }
    _priority = value;
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _priority?.register(this);
  }

  @override
  void detach() {
    _priority?.unregister(this);
    super.detach();
  }

  /// Where a tap at [position], in this scope's coordinates, goes when it
  /// lands in a target's margin: on that target, or null when no target
  /// takes it.
  Offset? claimAt(Offset position) {
    if (!size.contains(position)) {
      return null;
    }

    return _marginClaimAt(position);
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (!size.contains(position)) {
      return false;
    }

    final claim = _marginClaimAt(position);
    if (claim == null) {
      return super.hitTest(result, position: position);
    }

    final isHit = hitTestChildren(result, position: claim);
    if (isHit) {
      result.add(BoxHitTestEntry(this, position));
    }
    return isHit;
  }

  /// Where to hit-test for a tap at [position] in a target's margin: on
  /// the target, or null to hit-test as usual.
  Offset? _marginClaimAt(Offset position) {
    final child = this.child;
    if (child == null) {
      return null;
    }

    final margin = _nearestMarginAt(position);
    if (margin == null) {
      return null;
    }

    final onPosition = BoxHitTestResult();
    child.hitTest(onPosition, position: position);
    if (_isTakenElsewhere(onPosition, margin)) {
      return null;
    }

    final claim = MatrixUtils.transformPoint(
      margin.toScope,
      margin.target.ontoChild(margin.local),
    );
    final onTarget = BoxHitTestResult();
    child.hitTest(onTarget, position: claim);
    // Clipped, scrolled away or covered where it draws: it takes nothing.
    final reachesTarget = onTarget.path.any(
      (entry) => identical(entry.target, margin.target),
    );
    if (!reachesTarget) {
      return null;
    }

    return claim;
  }

  /// The target whose margin holds [position] and whose middle is nearest
  /// it, skipping any that draws under it.
  _Margin? _nearestMarginAt(Offset position) {
    _Margin? nearest;
    var nearestDistance = double.infinity;
    for (final target in _targets.all) {
      if (!target.attached || !target.hasSize || target.size.isEmpty) {
        continue;
      }

      final toScope = target.getTransformTo(this);
      final fromScope = Matrix4.tryInvert(toScope);
      if (fromScope == null) {
        continue;
      }

      final local = MatrixUtils.transformPoint(fromScope, position);
      final drawn = Offset.zero & target.size;
      final isInMargin =
          !drawn.contains(local) && target.touchRect.contains(local);
      if (!isInMargin) {
        continue;
      }

      final middle = MatrixUtils.transformPoint(toScope, drawn.center);
      final distance = (middle - position).distanceSquared;
      if (distance >= nearestDistance) {
        continue;
      }

      nearestDistance = distance;
      nearest = (target: target, local: local, toScope: toScope);
    }
    return nearest;
  }

  /// Whether the tap [onPosition] hit belongs to something other than
  /// [margin]'s target: a control or a [TouchRegion] that doesn't hold
  /// the target, such as the next tab or chip, text outside it, such as a setting's title beside its
  /// reset, or the content of a control that holds it, such as a tab's
  /// label. Text is never a neighbour's margin: a finger on words means
  /// those words.
  bool _isTakenElsewhere(BoxHitTestResult onPosition, _Margin margin) {
    final target = margin.target;
    final targetRect = MatrixUtils.transformRect(
      margin.toScope,
      Offset.zero & target.size,
    );

    var isOnContent = false;
    for (final entry in onPosition.path) {
      final box = entry.target;
      if (box is! RenderBox || identical(box, this)) {
        continue;
      }
      if (identical(box, target)) {
        return true;
      }

      final boxRect = _rectInScope(box, entry.transform);
      if (boxRect == null) {
        continue;
      }

      final isTarget = _targets.contains(box);
      final isControl =
          isTarget ||
          box is RenderPointerListener ||
          box is RenderTouchRegion ||
          (box is RenderParagraph && _isOnWords(box, entry));
      final holdsTarget = _holds(boxRect, targetRect);
      if (!holdsTarget && isControl) {
        return true;
      }
      if (!holdsTarget) {
        isOnContent = true;
        continue;
      }
      if (isOnContent && isTarget) {
        return true;
      }
    }
    return false;
  }

  /// Whether [entry] is on [paragraph]'s words, not the room its box
  /// leaves after them, as an expanded title's beside its row's buttons.
  bool _isOnWords(RenderParagraph paragraph, HitTestEntry entry) {
    if (entry is! BoxHitTestEntry) {
      return false;
    }

    final length = paragraph.text.toPlainText().length;
    final words = paragraph.getBoxesForSelection(
      TextSelection(baseOffset: 0, extentOffset: length),
    );
    return words.any(
      (word) => word.toRect().inflate(_tolerance).contains(entry.localPosition),
    );
  }

  Rect? _rectInScope(RenderBox box, Matrix4? fromScope) {
    if (fromScope == null) {
      return null;
    }

    final toScope = Matrix4.tryInvert(fromScope);
    if (toScope == null) {
      return null;
    }

    return MatrixUtils.transformRect(toScope, Offset.zero & box.size);
  }

  bool _holds(Rect outer, Rect inner) =>
      outer.left - _tolerance <= inner.left &&
      outer.top - _tolerance <= inner.top &&
      outer.right + _tolerance >= inner.right &&
      outer.bottom + _tolerance >= inner.bottom;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(IntProperty('targets', _targets.all.length));
  }
}

/// A target whose margin a tap is in: the tap in its coordinates, and the
/// transform from them to the scope's.
typedef _Margin = ({
  RenderMinTouchSize target,
  Offset local,
  Matrix4 toScope,
});
