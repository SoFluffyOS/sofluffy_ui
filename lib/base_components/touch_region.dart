import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:sofluffy_ui/base_components/touch_scope.dart';
import 'package:sofluffy_ui/base_components/touch_target.dart';

/// A part of a [TouchScope] whose taps stay its own, such as a chip: a
/// [TouchTarget] outside it never takes a tap on it, as with another
/// control, so the next chip's remove button doesn't take a tap on this
/// chip's edge. Targets inside it take the taps on it around them as
/// usual. Outside a scope, or for a pointer, it changes nothing.
class TouchRegion extends SingleChildRenderObjectWidget {
  const TouchRegion({super.key, required Widget super.child});

  @override
  RenderTouchRegion createRenderObject(BuildContext context) =>
      RenderTouchRegion();
}

/// What [TouchRegion] lays out: its child, marked for [TouchScope]'s hit
/// test.
class RenderTouchRegion extends RenderProxyBox {
  RenderTouchRegion({RenderBox? child}) : super(child);
}
