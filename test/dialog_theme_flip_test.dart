import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sofluffy_ui/sofluffy_ui.dart';

final _dark = FluffyThemeData.fallback().copyWith(
  brightness: Brightness.dark,
  platform: TargetPlatform.iOS,
);
final _light = FluffyThemeData.fallback().copyWith(
  brightness: Brightness.light,
  platform: TargetPlatform.iOS,
);

/// An app whose theme sits above its navigator, as Lumide's does, with a
/// [ValueNotifier] to flip it; [opener] builds what opens the dialog.
Widget _app(
  ValueNotifier<FluffyThemeData> theme, {
  required Widget Function(BuildContext context) opener,
}) => ValueListenableBuilder(
  valueListenable: theme,
  builder: (context, data, _) => WidgetsApp(
    color: const Color(0xFF000000),
    pageRouteBuilder: <T>(settings, builder) => PageRouteBuilder<T>(
      settings: settings,
      pageBuilder: (context, _, _) => builder(context),
    ),
    builder: (context, child) => FluffyTheme(
      data: data,
      child: child ?? const SizedBox.shrink(),
    ),
    home: Builder(builder: opener),
  ),
);

Color? _cardColor(WidgetTester tester) =>
    tester.widget<RoundCard>(find.byType(RoundCard)).color;

void main() {
  testWidgets('a card dialog follows the app flipping from dark to light '
      'while it is open', (tester) async {
    final theme = ValueNotifier(_dark);
    addTearDown(theme.dispose);

    await tester.pumpWidget(
      _app(
        theme,
        opener: (context) => GestureDetector(
          onTap: () => ConfirmDialog.show(
            context,
            title: 'Delete file?',
            negativeText: 'Cancel',
            positiveText: 'Delete',
          ),
          child: const Text('open'),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(_cardColor(tester), _dark.colors.neutral7);

    theme.value = _light;
    await tester.pumpAndSettle();

    expect(_cardColor(tester), _light.colors.neutral1);
  });

  testWidgets('a dialog opened under a theme of its own keeps it', (
    tester,
  ) async {
    final theme = ValueNotifier(_light);
    addTearDown(theme.dispose);

    await tester.pumpWidget(
      _app(
        theme,
        opener: (context) => FluffyTheme(
          data: _dark,
          child: Builder(
            builder: (context) => GestureDetector(
              onTap: () => ConfirmDialog.show(
                context,
                title: 'Delete file?',
                negativeText: 'Cancel',
                positiveText: 'Delete',
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(_cardColor(tester), _dark.colors.neutral7);
  });

  testWidgets('a radio options dialog follows a flip too', (tester) async {
    final theme = ValueNotifier(_dark);
    addTearDown(theme.dispose);

    await tester.pumpWidget(
      _app(
        theme,
        opener: (context) => GestureDetector(
          onTap: () => RadioOptionsDialog.show<String>(
            context,
            title: 'Encoding',
            message: null,
            cancelText: 'Cancel',
            confirmText: 'Choose',
            values: const ['UTF-8', 'Latin-1'],
            itemLabelBuilder: (value) => value,
          ),
          child: const Text('open'),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(_cardColor(tester), _dark.colors.neutral7);

    theme.value = _light;
    await tester.pumpAndSettle();

    expect(_cardColor(tester), _light.colors.neutral1);
  });
}
