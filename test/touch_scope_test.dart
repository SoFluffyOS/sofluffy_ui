import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sofluffy_ui/sofluffy_ui.dart';

void main() {
  Widget app(
    Widget child, {
    FluffyDensity density = FluffyDensity.compactTouch,
  }) => FluffyDensityScope(
    density: density,
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: FluffyTheme(
        data: FluffyThemeData.fallback(),
        child: Align(alignment: Alignment.topLeft, child: child),
      ),
    ),
  );

  Widget icon(String name, List<String> taps) => Tappable(
    key: Key(name),
    onTap: () => taps.add(name),
    child: SizedBox.square(key: Key('$name drawn'), dimension: 16),
  );

  /// A padded bar of [children] under a scope, room for their margins.
  Widget bar(List<Widget> children) => TouchScope(
    child: Padding(
      padding: const EdgeInsets.all(40),
      child: Row(mainAxisSize: MainAxisSize.min, children: children),
    ),
  );

  Rect rectOf(WidgetTester tester, String name) =>
      tester.getRect(find.byKey(Key(name)));

  group('layout', () {
    testWidgets('under a scope, a target lays out at its own size', (
      tester,
    ) async {
      final taps = <String>[];
      await tester.pumpWidget(app(bar([icon('a', taps)])));

      expect(tester.getSize(find.byKey(const Key('a'))), const Size(16, 16));
    });

    testWidgets("two icons are as far apart as a pointer's", (tester) async {
      final taps = <String>[];
      Widget icons() => bar([icon('a', taps), Spacing.h8, icon('b', taps)]);

      await tester.pumpWidget(app(icons(), density: FluffyDensity.pointer));
      final pointerGap = rectOf(tester, 'b').left - rectOf(tester, 'a').right;

      await tester.pumpWidget(app(icons()));
      final touchGap = rectOf(tester, 'b').left - rectOf(tester, 'a').right;

      expect(touchGap, pointerGap);
      expect(touchGap, Spacing.d8);
    });

    testWidgets('without a scope, a target grows in layout as before', (
      tester,
    ) async {
      final taps = <String>[];
      await tester.pumpWidget(app(icon('a', taps)));

      expect(
        tester.getSize(find.byKey(const Key('a'))),
        Size.square(Spacing.d48),
      );
      expect(
        TouchTarget.layoutSizeOf(tester.element(find.byKey(const Key('a')))),
        Spacing.d48,
      );
    });

    testWidgets('under a scope, targets take no room for their margins', (
      tester,
    ) async {
      final taps = <String>[];
      await tester.pumpWidget(app(bar([icon('a', taps)])));

      expect(
        TouchTarget.layoutSizeOf(tester.element(find.byKey(const Key('a')))),
        0,
      );
    });
  });

  group('hits', () {
    testWidgets('a tap in the margin, outside what the target draws, '
        'reaches it', (tester) async {
      final taps = <String>[];
      await tester.pumpWidget(app(bar([icon('a', taps)])));

      final drawn = rectOf(tester, 'a');
      await tester.tapAt(drawn.centerRight + const Offset(12, 0));
      await tester.tapAt(drawn.topCenter - const Offset(0, 12));

      expect(taps, ['a', 'a']);
    });

    testWidgets('a tap past the margin reaches nothing', (tester) async {
      final taps = <String>[];
      await tester.pumpWidget(app(bar([icon('a', taps)])));

      final drawn = rectOf(tester, 'a');
      await tester.tapAt(drawn.centerRight + const Offset(20, 0));

      expect(taps, isEmpty);
    });

    testWidgets('between two icons, the nearer one takes the tap', (
      tester,
    ) async {
      final taps = <String>[];
      await tester.pumpWidget(
        app(bar([icon('a', taps), Spacing.h8, icon('b', taps)])),
      );

      final a = rectOf(tester, 'a');
      final b = rectOf(tester, 'b');
      // Both margins hold these points: 16pt either side of each icon.
      await tester.tapAt(Offset(a.right + 2, a.center.dy));
      await tester.tapAt(Offset(b.left - 2, b.center.dy));
      // Past b's far side, only b's margin.
      await tester.tapAt(Offset(b.right + 10, b.center.dy));

      expect(taps, ['a', 'b', 'b']);
    });

    testWidgets("a tap on another control's drawn box goes to that "
        'control', (tester) async {
      final taps = <String>[];
      await tester.pumpWidget(
        app(
          bar([
            Tappable(
              key: const Key('wide'),
              onTap: () => taps.add('wide'),
              child: const SizedBox(width: 80, height: 16),
            ),
            icon('a', taps),
          ]),
        ),
      );

      final wide = rectOf(tester, 'wide');
      await tester.tapAt(wide.centerRight - const Offset(4, 0));

      expect(taps, ['wide']);
    });

    testWidgets("a tap on a control's label goes to the control, a tap on "
        'its empty space beside the icon to the icon', (tester) async {
      final taps = <String>[];
      await tester.pumpWidget(
        app(
          TouchScope(
            child: Padding(
              padding: const EdgeInsets.all(40),
              child: Tappable(
                key: const Key('tab'),
                onTap: () => taps.add('tab'),
                child: SizedBox(
                  height: 44,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(
                        key: Key('label'),
                        width: 60,
                        height: 16,
                        child: ColoredBox(color: Color(0xFF000000)),
                      ),
                      Spacing.h4,
                      icon('close', taps),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      final label = rectOf(tester, 'label');
      final close = rectOf(tester, 'close');
      expect(close.left - label.right, Spacing.d4);

      await tester.tapAt(label.centerRight - const Offset(2, 0));
      await tester.tapAt(Offset(label.right + 2, close.center.dy));
      await tester.tapAt(close.bottomCenter + const Offset(0, 6));

      expect(taps, ['tab', 'close', 'close']);
    });

    testWidgets("a region keeps its taps from a neighbour's target, and "
        'gives the ones around its own', (tester) async {
      final taps = <String>[];
      Widget chip(String name) => TouchRegion(
        child: ColoredBox(
          key: Key('$name chip'),
          color: const Color(0xFF888888),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(6, 2, 2, 2),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(width: 40, height: 16),
                icon(name, taps),
              ],
            ),
          ),
        ),
      );
      await tester.pumpWidget(app(bar([chip('a'), Spacing.h6, chip('b')])));

      final chipB = rectOf(tester, 'b chip');
      final drawnA = rectOf(tester, 'a');
      expect(chipB.left - drawnA.right, lessThan(Spacing.d16));

      await tester.tapAt(Offset(chipB.left + 2, drawnA.center.dy));
      expect(taps, isEmpty, reason: "b's edge isn't a's remove button");

      await tester.tapAt(drawnA.centerLeft - const Offset(4, 0));
      await tester.tapAt(drawnA.bottomCenter + const Offset(0, 8));
      expect(taps, ['a', 'a']);
    });

    testWidgets('text beside an icon keeps its tap: a finger on words means '
        'them, never the next control', (tester) async {
      final taps = <String>[];
      await tester.pumpWidget(
        app(
          bar([
            const SizedBox(
              key: Key('text'),
              width: 60,
              height: 16,
              child: Text(
                '/usr/local/bin/dart',
                maxLines: 1,
                softWrap: false,
                style: TextStyle(fontSize: 10),
              ),
            ),
            icon('a', taps),
          ]),
        ),
      );

      final text = rectOf(tester, 'text');
      await tester.tapAt(text.centerRight - const Offset(4, 0));
      expect(taps, isEmpty);

      final drawnIcon = rectOf(tester, 'a');
      await tester.tapAt(drawnIcon.centerRight + const Offset(6, 0));
      expect(taps, ['a']);
    });

    testWidgets('a pointer gets no margin, scope or not', (tester) async {
      final taps = <String>[];
      await tester.pumpWidget(
        app(bar([icon('a', taps)]), density: FluffyDensity.pointer),
      );

      final drawn = rectOf(tester, 'a');
      expect(drawn.size, const Size(16, 16));
      await tester.tapAt(drawn.centerRight + const Offset(4, 0));
      expect(taps, isEmpty);

      await tester.tapAt(drawn.center);
      expect(taps, ['a']);
    });

    testWidgets('the margin follows a transform', (tester) async {
      final taps = <String>[];
      await tester.pumpWidget(
        app(
          TouchScope(
            child: SizedBox(
              width: 300,
              height: 200,
              child: Transform.translate(
                offset: const Offset(100, 60),
                child: Align(
                  alignment: Alignment.topLeft,
                  child: icon('a', taps),
                ),
              ),
            ),
          ),
        ),
      );

      final drawn = rectOf(tester, 'a');
      expect(drawn.topLeft, const Offset(100, 60));
      await tester.tapAt(drawn.centerLeft - const Offset(12, 0));

      expect(taps, ['a']);
    });

    testWidgets('the margin follows scrolling, and a target scrolled out of '
        'view takes nothing', (tester) async {
      final taps = <String>[];
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        app(
          TouchScope(
            child: SizedBox(
              width: 200,
              height: 200,
              child: SingleChildScrollView(
                controller: controller,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 100),
                    Padding(
                      padding: const EdgeInsets.only(left: 40),
                      child: icon('a', taps),
                    ),
                    const SizedBox(height: 400),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      controller.jumpTo(50);
      await tester.pump();
      final drawn = rectOf(tester, 'a');
      expect(drawn.top, 50);
      await tester.tapAt(drawn.centerRight + const Offset(12, 0));
      expect(taps, ['a']);

      // Its bottom 4pt above the view's top: the margin reaches into it.
      controller.jumpTo(120);
      await tester.pump();
      expect(rectOf(tester, 'a').bottom, -4);
      await tester.tapAt(Offset(rectOf(tester, 'a').center.dx, 4));
      expect(taps, ['a']);
    });

    testWidgets('a target dropped from the tree leaves the scope', (
      tester,
    ) async {
      final taps = <String>[];
      await tester.pumpWidget(app(bar([icon('a', taps)])));
      final drawn = rectOf(tester, 'a');

      await tester.pumpWidget(app(bar([const SizedBox.square(dimension: 16)])));
      await tester.tapAt(drawn.centerRight + const Offset(12, 0));

      expect(taps, isEmpty);
      final scope = tester.renderObject<RenderTouchScope>(
        find.byType(TouchScope),
      );
      expect(scope.targets.all, isEmpty);
    });
  });
}
