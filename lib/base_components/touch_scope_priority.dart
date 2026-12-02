import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:sofluffy_ui/base_components/render_touch_scope.dart';
import 'package:sofluffy_ui/base_components/touch_scope.dart';
import 'package:sofluffy_ui/base_components/touch_target.dart';

/// Gives the [TouchScope]s below first claim on the taps in their
/// [TouchTarget]s' margins, over a grab that reaches past its own box, such
/// as a split divider's, wider than the gap it sits in, reaching over the
/// tab strip beside it.
///
/// A tap such a grab takes goes instead to the target whose margin holds
/// it, as the scope would hand it over. Taps a box takes within its own
/// bounds, such as on a panel drawn over the scope, and taps no target
/// claims, such as on the divider's line or the gap, hit-test as usual.
class TouchScopePriority extends StatefulWidget {
  const TouchScopePriority({super.key, required this.child});

  final Widget child;

  /// The scopes of the nearest [TouchScopePriority], or null without one.
  static TouchScopePriorityScopes? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<_TouchScopePriorityMarker>()
      ?.scopes;

  @override
  State<TouchScopePriority> createState() => _TouchScopePriorityState();
}

class _TouchScopePriorityState extends State<TouchScopePriority> {
  final _scopes = TouchScopePriorityScopes();

  @override
  Widget build(BuildContext context) => _TouchScopePriorityMarker(
    scopes: _scopes,
    child: _TouchScopePriorityBox(scopes: _scopes, child: widget.child),
  );
}

/// The [TouchScope]s a [TouchScopePriority] gives first claim, registered
/// while they're attached.
class TouchScopePriorityScopes {
  final _scopes = <RenderTouchScope>{};

  Iterable<RenderTouchScope> get all => _scopes;

  void register(RenderTouchScope scope) => _scopes.add(scope);

  void unregister(RenderTouchScope scope) => _scopes.remove(scope);
}

class _TouchScopePriorityMarker extends InheritedWidget {
  const _TouchScopePriorityMarker({required this.scopes, required super.child});

  final TouchScopePriorityScopes scopes;

  @override
  bool updateShouldNotify(_TouchScopePriorityMarker oldWidget) =>
      !identical(scopes, oldWidget.scopes);
}

class _TouchScopePriorityBox extends SingleChildRenderObjectWidget {
  const _TouchScopePriorityBox({required this.scopes, super.child});

  final TouchScopePriorityScopes scopes;

  @override
  RenderTouchScopePriority createRenderObject(BuildContext context) =>
      RenderTouchScopePriority(scopes: scopes);

  @override
  void updateRenderObject(
    BuildContext context,
    RenderTouchScopePriority renderObject,
  ) {
    renderObject.scopes = scopes;
  }
}

/// What [TouchScopePriority] lays out: its child, hit-tested so a tap a
/// grab takes past its own box reaches the [TouchScope] target whose
/// margin holds it.
class RenderTouchScopePriority extends RenderProxyBox {
  RenderTouchScopePriority({
    required TouchScopePriorityScopes scopes,
    RenderBox? child,
  }) : _scopes = scopes,
       super(child);

  /// How far past its box a hit may be and still count as within it, for
  /// rounding in transforms.
  static const _tolerance = 0.5;

  TouchScopePriorityScopes _scopes;
  TouchScopePriorityScopes get scopes => _scopes;
  set scopes(TouchScopePriorityScopes value) {
    if (identical(_scopes, value)) {
      return;
    }
    _scopes = value;
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (!size.contains(position)) {
      return false;
    }

    final claim = _claimAt(position);
    if (claim == null) {
      return super.hitTest(result, position: position);
    }

    final isHit = hitTestChildren(result, position: claim);
    if (isHit) {
      result.add(BoxHitTestEntry(this, position));
    }
    return isHit;
  }

  /// Where to hit-test for a tap at [position]: on the target a scope
  /// hands it to, or null to hit-test as usual.
  Offset? _claimAt(Offset position) {
    final child = this.child;
    if (child == null) {
      return null;
    }

    final holding = _scopesHolding(position).toList();
    if (holding.isEmpty) {
      return null;
    }

    final onPosition = BoxHitTestResult();
    child.hitTest(onPosition, position: position);
    final isTakenByGrab =
        _isTakenPastBox(onPosition) &&
        !holding.any((held) => _reaches(onPosition, held.scope));
    if (!isTakenByGrab) {
      return null;
    }

    for (final (:scope, :local, :toScope) in holding) {
      final claim = scope.claimAt(local);
      if (claim == null) {
        continue;
      }

      final claimHere = MatrixUtils.transformPoint(toScope, claim);
      final onClaim = BoxHitTestResult();
      child.hitTest(onClaim, position: claimHere);
      if (_reaches(onClaim, scope)) {
        return claimHere;
      }
    }
    return null;
  }

  /// The scopes whose box holds [position], with it in their coordinates.
  Iterable<_Holding> _scopesHolding(Offset position) sync* {
    for (final scope in _scopes.all) {
      if (!scope.attached || !scope.hasSize) {
        continue;
      }

      final toScope = scope.getTransformTo(this);
      final fromScope = Matrix4.tryInvert(toScope);
      if (fromScope == null) {
        continue;
      }

      final local = MatrixUtils.transformPoint(fromScope, position);
      if (scope.size.contains(local)) {
        yield (scope: scope, local: local, toScope: toScope);
      }
    }
  }

  bool _reaches(BoxHitTestResult result, RenderTouchScope scope) =>
      result.path.any((entry) => identical(entry.target, scope));

  /// Whether a box on [onPosition]'s path took it outside its own bounds,
  /// as a divider's grab does past the gap it lays out in.
  bool _isTakenPastBox(BoxHitTestResult onPosition) =>
      onPosition.path.any((entry) {
        if (entry is! BoxHitTestEntry) {
          return false;
        }

        final bounds = (Offset.zero & entry.target.size).inflate(_tolerance);
        return !bounds.contains(entry.localPosition);
      });

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(IntProperty('scopes', _scopes.all.length));
  }
}

/// A scope whose box holds a tap: the tap in its coordinates, and the
/// transform from them to the priority's.
typedef _Holding = ({
  RenderTouchScope scope,
  Offset local,
  Matrix4 toScope,
});
