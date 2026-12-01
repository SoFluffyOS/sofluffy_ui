import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sofluffy_ui/sofluffy_ui.dart';

void main() {
  Future<void> pump(WidgetTester tester, Widget child) => tester.pumpWidget(
    WidgetsApp(
      color: const Color(0xFF000000),
      builder: (_, _) => FluffyTheme(
        data: FluffyThemeData.fallback(),
        child: Center(child: child),
      ),
    ),
  );

  Color? fillOf(WidgetTester tester) {
    final container = tester.widget<AnimatedContainer>(
      find.descendant(
        of: find.byType(Button),
        matching: find.byType(AnimatedContainer),
      ),
    );
    return switch (container.decoration) {
      final ShapeDecoration decoration => decoration.color,
      _ => null,
    };
  }

  testWidgets('a primary with nothing to call is disabled, in a muted fill '
      'rather than a faded accent', (tester) async {
    await pump(
      tester,
      const Button(variant: ButtonVariant.primary, label: 'Nothing to Commit'),
    );
    final context = tester.element(find.byType(Button));
    final primary = context.fluffyTheme.colors.primary;

    final fill = fillOf(tester);
    expect(fill, isNotNull);
    expect(fill?.toARGB32(), isNot(primary.toARGB32()));
    expect(
      fill?.toARGB32(),
      isNot(primary.withValues(alpha: 0.5).toARGB32()),
    );

    var pressed = 0;
    await pump(
      tester,
      Button(
        variant: ButtonVariant.primary,
        label: 'Commit',
        onPressed: () => pressed++,
      ),
    );
    expect(fillOf(tester)?.toARGB32(), primary.toARGB32());
    await tester.tap(find.byType(Button));
    expect(pressed, 1);
  });

  testWidgets('a destructive answer that is disabled is muted too', (
    tester,
  ) async {
    await pump(
      tester,
      const Button(
        variant: ButtonVariant.destructive,
        label: 'Delete',
        enable: false,
      ),
    );

    expect(
      fillOf(tester)?.toARGB32(),
      isNot(FluffyColors.destructive.toARGB32()),
    );
  });

  testWidgets("under a finger a disabled button keeps its target's size, so "
      'it doesn\'t grow as it turns on', (tester) async {
    Widget under(Widget button) => FluffyDensityScope(
      density: FluffyDensity.compactTouch,
      child: button,
    );

    await pump(
      tester,
      under(const Button(variant: ButtonVariant.primary, label: 'Commit')),
    );
    final disabled = tester.getSize(find.byType(Button));

    await pump(
      tester,
      under(
        Button(
          variant: ButtonVariant.primary,
          label: 'Commit',
          onPressed: () {},
        ),
      ),
    );
    expect(tester.getSize(find.byType(Button)), disabled);
  });
}
