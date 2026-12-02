import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sofluffy_ui/sofluffy_ui.dart';

void main() {
  // A warm light palette whose dividers sit close to its cards, as
  // Lumide's light themes do.
  const cream = ColorData(
    primary: Color(0xFFD9822B),
    secondary: Color(0xFF5856D6),
    neutral1: Color(0xFFEFEBE3),
    neutral2: Color(0xFFF8F6F1),
    neutral3: Color(0xFFE4DED4),
    neutral4: Color(0xFF889096),
    neutral5: Color(0xFF6C7275),
    neutral6: Color(0xFF2A2F33),
    neutral7: Color(0xFF141718),
  );

  Future<Color?> outlineOf(
    WidgetTester tester, {
    required Brightness brightness,
  }) async {
    await tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xFF000000),
        builder: (_, _) => FluffyTheme(
          data: FluffyThemeData(
            colors: cream,
            typography: TypographyData.fallback(),
            brightness: brightness,
          ),
          child: Center(
            child: Button(
              variant: ButtonVariant.ghost,
              label: 'Cancel',
              onPressed: () {},
            ),
          ),
        ),
      ),
    );

    final container = tester.widget<AnimatedContainer>(
      find.descendant(
        of: find.byType(Button),
        matching: find.byType(AnimatedContainer),
      ),
    );
    return switch (container.decoration) {
      ShapeDecoration(shape: RoundedSuperellipseBorder(:final side)) =>
        side.color,
      _ => null,
    };
  }

  testWidgets("a light ghost button's outline reads on a light card", (
    tester,
  ) async {
    final outline = await outlineOf(tester, brightness: Brightness.light);

    expect(outline, isNotNull);
    final card = cream.neutral1;
    final onCard = contrastRatio(outline ?? card, card);
    expect(onCard, greaterThan(contrastRatio(cream.neutral3, card) * 1.3));
    expect(onCard, lessThan(contrastRatio(cream.neutral4, card)));
  });

  testWidgets('a dark ghost button keeps its outline', (tester) async {
    final outline = await outlineOf(tester, brightness: Brightness.dark);

    expect(outline, cream.neutral5);
  });

  ShapeDecoration decorationOf(WidgetTester tester) {
    final container = tester.widget<AnimatedContainer>(
      find.descendant(
        of: find.byType(Button),
        matching: find.byType(AnimatedContainer),
      ),
    );
    final decoration = container.decoration;
    if (decoration is! ShapeDecoration) {
      fail('The button draws no shape');
    }
    return decoration;
  }

  Future<void> pumpGhost(
    WidgetTester tester, {
    required Brightness brightness,
    VoidCallback? onPressed,
  }) => tester.pumpWidget(
    WidgetsApp(
      color: const Color(0xFF000000),
      builder: (_, _) => FluffyTheme(
        data: FluffyThemeData(
          colors: cream,
          typography: TypographyData.fallback(),
          brightness: brightness,
        ),
        child: Center(
          child: Button(
            variant: ButtonVariant.ghost,
            label: 'Send',
            onPressed: onPressed,
          ),
        ),
      ),
    ),
  );

  for (final brightness in Brightness.values) {
    testWidgets('a ${brightness.name} ghost button is clear at rest and '
        'disabled, filled under the pointer', (tester) async {
      await pumpGhost(tester, brightness: brightness);
      expect(decorationOf(tester).color?.a, 0, reason: 'disabled');

      await pumpGhost(tester, brightness: brightness, onPressed: () {});
      expect(decorationOf(tester).color?.a, 0, reason: 'at rest');
      final shape = decorationOf(tester).shape;
      if (shape is! RoundedSuperellipseBorder) {
        fail('The button is not rounded');
      }
      expect(shape.side.color.a, greaterThan(0), reason: 'its outline');

      FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.alwaysTraditional;
      addTearDown(
        () => FocusManager.instance.highlightStrategy =
            FocusHighlightStrategy.automatic,
      );
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      await mouse.addPointer(location: Offset.zero);
      await mouse.moveTo(tester.getCenter(find.byType(Button)));
      await tester.pumpAndSettle();
      expect(decorationOf(tester).color?.a, 1, reason: 'hovered');
    });
  }
}
