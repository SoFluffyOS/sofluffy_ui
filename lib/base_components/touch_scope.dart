import 'package:flutter/widgets.dart';
import 'package:sofluffy_ui/base_components/render_touch_scope.dart';
import 'package:sofluffy_ui/base_components/touch_scope_priority.dart';
import 'package:sofluffy_ui/base_components/touch_target.dart';
import 'package:sofluffy_ui/themes/fluffy_density.dart';

/// Takes the taps around the [TouchTarget]s below it, so under touch they
/// lay out and draw at their own size, as for a pointer, and still take a
/// [FluffyDensity.minTarget] square of taps centred on them.
///
/// A tap in a target's margin goes to that target, unless it lands on
/// another control: one that doesn't hold the target, such as the next
/// tab, or the content of one that does, such as a tab's label beside its
/// close button. Where margins overlap, the target whose middle is nearest
/// takes it. Other taps hit-test as usual.
///
/// Place it on what covers the margins, such as a bar, a sheet or a row:
/// a margin outside the scope's box takes no taps.
class TouchScope extends StatefulWidget {
  const TouchScope({super.key, required this.child});

  final Widget child;

  /// The targets of the nearest [TouchScope], or null without one.
  static TouchScopeTargets? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_TouchScopeMarker>()?.targets;

  @override
  State<TouchScope> createState() => _TouchScopeState();
}

class _TouchScopeState extends State<TouchScope> {
  final _targets = TouchScopeTargets();

  @override
  Widget build(BuildContext context) => _TouchScopeMarker(
    targets: _targets,
    child: _TouchScopeBox(targets: _targets, child: widget.child),
  );
}

/// The [TouchTarget]s a [TouchScope] takes taps for, registered while
/// they're attached.
class TouchScopeTargets {
  final _targets = <RenderMinTouchSize>{};

  Iterable<RenderMinTouchSize> get all => _targets;

  bool contains(Object? target) => _targets.contains(target);

  void register(RenderMinTouchSize target) => _targets.add(target);

  void unregister(RenderMinTouchSize target) => _targets.remove(target);
}

class _TouchScopeMarker extends InheritedWidget {
  const _TouchScopeMarker({required this.targets, required super.child});

  final TouchScopeTargets targets;

  @override
  bool updateShouldNotify(_TouchScopeMarker oldWidget) =>
      !identical(targets, oldWidget.targets);
}

class _TouchScopeBox extends SingleChildRenderObjectWidget {
  const _TouchScopeBox({required this.targets, super.child});

  final TouchScopeTargets targets;

  @override
  RenderTouchScope createRenderObject(BuildContext context) => RenderTouchScope(
    targets: targets,
    priority: TouchScopePriority.maybeOf(context),
  );

  @override
  void updateRenderObject(
    BuildContext context,
    RenderTouchScope renderObject,
  ) {
    renderObject
      ..targets = targets
      ..priority = TouchScopePriority.maybeOf(context);
  }
}
