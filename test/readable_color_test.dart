import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sofluffy_ui/sofluffy_ui.dart';

void main() {
  test('a colour that reads already stays as it is', () {
    const black = Color(0xFF000000);
    const white = Color(0xFFFFFFFF);

    expect(readableOn(black, white, toward: black), black);
  });

  test('a faint colour moves toward the text until it reads at 4.5:1', () {
    const grey = Color(0xFF8E8E93);
    const field = Color(0xFFF2F2F7);
    const text = Color(0xFF000000);

    final readable = readableOn(grey, field, toward: text);

    expect(contrastRatio(grey, field), lessThan(4.5));
    expect(contrastRatio(readable, field), greaterThanOrEqualTo(4.5));
    expect(readable, isNot(text));
  });

  testWidgets("a field's placeholder reads at 4.5:1", (tester) async {
    final theme = FluffyThemeData.fallback();
    await tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xFF000000),
        builder: (context, child) => FluffyTheme(
          data: theme,
          child: child ?? const SizedBox.shrink(),
        ),
        pageRouteBuilder: <T>(settings, builder) => PageRouteBuilder<T>(
          settings: settings,
          pageBuilder: (context, _, _) => builder(context),
        ),
        home: const Center(
          child: SizedBox(width: 280, child: InputText(hintText: 'Search')),
        ),
      ),
    );

    final hint = tester.widget<Text>(find.text('Search'));
    final hintColor = hint.style?.color;
    final background = switch (theme.isDark) {
      true => theme.colors.neutral6,
      false => theme.colors.neutral2,
    };
    if (hintColor == null) {
      fail('The placeholder has no colour');
    }

    expect(contrastRatio(hintColor, background), greaterThanOrEqualTo(4.5));
  });
}
