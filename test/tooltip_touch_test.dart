import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sofluffy_ui/sofluffy_ui.dart';

void main() {
  final held = kLongPressTimeout + kPressTimeout;

  Widget buildApp({
    required Widget child,
    FluffyDensity density = FluffyDensity.compactTouch,
  }) {
    return MediaQuery(
      data: const MediaQueryData(size: Size(390, 844)),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: FluffyTheme(
          data: FluffyThemeData.fallback(),
          child: FluffyDensityScope(
            density: density,
            child: Overlay(
              initialEntries: [OverlayEntry(builder: (context) => child)],
            ),
          ),
        ),
      ),
    );
  }

  Widget centered(Widget child) =>
      Align(alignment: const Alignment(0, -0.5), child: child);

  /// A plain tooltip beside the one under test, so a test that expects
  /// nothing also checks that a long press does show a tooltip there.
  Widget withControl(Widget child) => Stack(
    children: [
      centered(child),
      const Align(
        alignment: Alignment(0, 0.5),
        child: FluffyTooltip(message: 'Control', child: Text('Plain')),
      ),
    ],
  );

  Future<void> expectLongPressShowsControl(WidgetTester tester) async {
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('Plain')),
    );
    await tester.pump(held);

    expect(find.text('Control'), findsOneWidget);

    await gesture.up();
  }

  group('FluffyTooltip under touch', () {
    testWidgets('a long press shows the name above the target', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildApp(
          child: centered(
            const FluffyTooltip(message: 'New File', child: Text('Target')),
          ),
        ),
      );

      final gesture = await tester.startGesture(
        tester.getCenter(find.text('Target')),
      );
      addTearDown(gesture.up);
      await tester.pump(held);

      expect(find.text('New File'), findsOneWidget);
      final tooltip = tester.getRect(find.text('New File'));
      expect(tooltip.bottom, lessThan(tester.getRect(find.text('Target')).top));
    });

    testWidgets('a long press shows it below when there is no room above', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildApp(
          child: const Align(
            alignment: Alignment.topCenter,
            child: FluffyTooltip(message: 'New File', child: Text('Target')),
          ),
        ),
      );

      final gesture = await tester.startGesture(
        tester.getCenter(find.text('Target')),
      );
      addTearDown(gesture.up);
      await tester.pump(held);

      final tooltip = tester.getRect(find.text('New File'));
      expect(tooltip.top, greaterThan(tester.getRect(find.text('Target')).top));
    });

    testWidgets('stays while the finger is down and hides after the lift', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildApp(
          child: centered(
            const FluffyTooltip(message: 'New File', child: Text('Target')),
          ),
        ),
      );

      final gesture = await tester.startGesture(
        tester.getCenter(find.text('Target')),
      );
      await tester.pump(held);
      await tester.pump(const Duration(seconds: 3));

      expect(find.text('New File'), findsOneWidget);

      await gesture.up();
      await tester.pump(const Duration(seconds: 1));

      expect(find.text('New File'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('New File'), findsNothing);
    });

    testWidgets('the next tap anywhere hides it at once', (tester) async {
      await tester.pumpWidget(
        buildApp(
          child: Stack(
            children: [
              centered(
                const FluffyTooltip(message: 'New File', child: Text('Target')),
              ),
              const Align(
                alignment: Alignment.bottomCenter,
                child: Text('Elsewhere'),
              ),
            ],
          ),
        ),
      );

      final gesture = await tester.startGesture(
        tester.getCenter(find.text('Target')),
      );
      await tester.pump(held);
      await gesture.up();
      await tester.pump();

      expect(find.text('New File'), findsOneWidget);

      await tester.tapAt(tester.getCenter(find.text('Elsewhere')));
      await tester.pump();

      expect(find.text('New File'), findsNothing);
    });

    testWidgets('a tap fires the button and shows nothing', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        buildApp(
          child: withControl(
            Tappable(
              tooltip: 'New File',
              onTap: () => taps++,
              child: const Text('Target'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Target'));
      await tester.pump();

      expect(taps, 1);

      await tester.pump(const Duration(seconds: 2));

      expect(find.text('New File'), findsNothing);
      await expectLongPressShowsControl(tester);
    });

    testWidgets('a long press names the button without pressing it', (
      tester,
    ) async {
      var taps = 0;
      await tester.pumpWidget(
        buildApp(
          child: centered(
            Tappable(
              tooltip: 'New File',
              onTap: () => taps++,
              child: const Text('Target'),
            ),
          ),
        ),
      );

      final gesture = await tester.startGesture(
        tester.getCenter(find.text('Target')),
      );
      await tester.pump(held);
      await gesture.up();
      await tester.pump();

      expect(find.text('New File'), findsOneWidget);
      expect(taps, 0);
    });

    testWidgets('a long press inside it keeps its own long press', (
      tester,
    ) async {
      var longPresses = 0;
      await tester.pumpWidget(
        buildApp(
          child: withControl(
            FluffyTooltip(
              message: 'New File',
              child: GestureDetector(
                onLongPress: () => longPresses++,
                child: const Text('Target'),
              ),
            ),
          ),
        ),
      );

      await tester.longPress(find.text('Target'));
      await tester.pump(const Duration(seconds: 2));

      expect(longPresses, 1);
      expect(find.text('New File'), findsNothing);
      await expectLongPressShowsControl(tester);
    });

    testWidgets('a long press around it keeps its own long press', (
      tester,
    ) async {
      var longPresses = 0;
      await tester.pumpWidget(
        buildApp(
          child: withControl(
            GestureDetector(
              onLongPress: () => longPresses++,
              child: const FluffyTooltip(
                message: 'New File',
                child: Text('Target'),
              ),
            ),
          ),
        ),
      );

      await tester.longPress(find.text('Target'));
      await tester.pump(const Duration(seconds: 2));

      expect(longPresses, 1);
      expect(find.text('New File'), findsNothing);
      await expectLongPressShowsControl(tester);
    });

    testWidgets('a long press that cancels the touch shows nothing', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildApp(
          child: withControl(
            const FluffyTooltip(message: 'New File', child: Text('Target')),
          ),
        ),
      );

      final gesture = await tester.startGesture(
        tester.getCenter(find.text('Target')),
      );
      await tester.pump(kLongPressTimeout);
      await gesture.cancel();
      await tester.pump(const Duration(seconds: 2));

      expect(find.text('New File'), findsNothing);
      await expectLongPressShowsControl(tester);
    });
  });

  group('FluffyTooltip under a pointer', () {
    testWidgets('shows on hover as before', (tester) async {
      await tester.pumpWidget(
        buildApp(
          density: FluffyDensity.pointer,
          child: centered(
            const FluffyTooltip(message: 'New File', child: Text('Target')),
          ),
        ),
      );

      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      addTearDown(mouse.removePointer);
      await mouse.moveTo(tester.getCenter(find.text('Target')));
      await tester.pump(FluffyDurations.tooltip);

      expect(find.text('New File'), findsOneWidget);

      await mouse.moveTo(Offset.zero);
      await tester.pump();

      expect(find.text('New File'), findsNothing);
    });

    testWidgets('a long press shows nothing', (tester) async {
      await tester.pumpWidget(
        buildApp(
          density: FluffyDensity.pointer,
          child: centered(
            const FluffyTooltip(message: 'New File', child: Text('Target')),
          ),
        ),
      );

      final gesture = await tester.startGesture(
        tester.getCenter(find.text('Target')),
      );
      addTearDown(gesture.up);
      await tester.pump(held);

      expect(find.text('New File'), findsNothing);
    });
  });
}
