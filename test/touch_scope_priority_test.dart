import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sofluffy_ui/sofluffy_ui.dart';

void main() {
  const grabReach = 10.0;

  /// A 4pt divider over a bar of one 16pt icon, its grab reaching
  /// [grabReach] past its box into the bar, hit-tested before the bar as a
  /// split's divider is.
  Widget split(
    List<String> taps, {
    FluffyDensity density = FluffyDensity.compactTouch,
    bool hasPriority = true,
    Widget? cover,
  }) {
    final layout = Stack(
      children: [
        Positioned(
          top: 104,
          left: 0,
          right: 0,
          child: TouchScope(
            child: SizedBox(
              height: 38,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.only(left: 100),
                  child: Tappable(
                    key: const Key('close'),
                    onTap: () => taps.add('close'),
                    child: const SizedBox.square(dimension: 16),
                  ),
                ),
              ),
            ),
          ),
        ),
        Positioned(
          top: 100,
          left: 0,
          right: 0,
          height: 4,
          child: _Grab(
            reach: grabReach,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (_) => taps.add('grab'),
            ),
          ),
        ),
        ?cover,
      ],
    );

    return FluffyDensityScope(
      density: density,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: FluffyTheme(
          data: FluffyThemeData.fallback(),
          child: switch (hasPriority) {
            true => TouchScopePriority(child: layout),
            false => layout,
          },
        ),
      ),
    );
  }

  Rect closeRect(WidgetTester tester) =>
      tester.getRect(find.byKey(const Key('close')));

  /// The top of the bar, in both the grab and the close icon's margin.
  Offset overlapAbove(WidgetTester tester) =>
      Offset(closeRect(tester).center.dx, 106);

  testWidgets("a tap where a grab reaches over a target's margin goes to "
      'the target', (tester) async {
    final taps = <String>[];
    await tester.pumpWidget(split(taps));

    await tester.tapAt(overlapAbove(tester));

    expect(taps, ['close']);
  });

  testWidgets('without the priority, the grab takes it', (tester) async {
    final taps = <String>[];
    await tester.pumpWidget(split(taps, hasPriority: false));

    await tester.tapAt(overlapAbove(tester));

    expect(taps, ['grab']);
  });

  testWidgets('a tap on the grab away from any target stays on the grab', (
    tester,
  ) async {
    final taps = <String>[];
    await tester.pumpWidget(split(taps));

    await tester.tapAt(const Offset(400, 106));
    await tester.tapAt(Offset(closeRect(tester).center.dx, 102));

    expect(taps, ['grab', 'grab']);
  });

  testWidgets('a box drawn over the scope keeps the taps within it', (
    tester,
  ) async {
    final taps = <String>[];
    await tester.pumpWidget(
      split(
        taps,
        cover: Positioned(
          top: 104,
          left: 0,
          width: 120,
          height: 4,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (_) => taps.add('cover'),
          ),
        ),
      ),
    );

    await tester.tapAt(overlapAbove(tester));

    expect(taps, ['cover']);
  });

  testWidgets('for a pointer, the grab keeps its reach', (tester) async {
    final taps = <String>[];
    await tester.pumpWidget(split(taps, density: FluffyDensity.pointer));

    await tester.tapAt(overlapAbove(tester));

    expect(taps, ['grab']);
  });
}

/// Hit-tests [child] across [reach] past its box on each side, as a
/// divider's grab does.
class _Grab extends SingleChildRenderObjectWidget {
  const _Grab({required this.reach, super.child});

  final double reach;

  @override
  _RenderGrab createRenderObject(BuildContext context) => _RenderGrab(reach);
}

class _RenderGrab extends RenderProxyBox {
  _RenderGrab(this.reach);

  final double reach;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    final grab = (Offset.zero & size).inflate(reach);
    if (!grab.contains(position)) {
      return false;
    }

    hitTestChildren(result, position: Offset(position.dx, size.height / 2));
    result.add(BoxHitTestEntry(this, position));
    return true;
  }
}
