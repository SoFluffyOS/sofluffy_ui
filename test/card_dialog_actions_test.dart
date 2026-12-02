import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sofluffy_ui/sofluffy_ui.dart';

/// An iPad-sized app on [platform], with what [opener] builds to open a
/// dialog.
Future<void> _pumpApp(
  WidgetTester tester, {
  required TargetPlatform platform,
  required void Function(BuildContext context) opener,
}) async {
  tester.view.physicalSize = const Size(1024, 1366);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    WidgetsApp(
      color: const Color(0xFF000000),
      pageRouteBuilder: <T>(settings, builder) => PageRouteBuilder<T>(
        settings: settings,
        pageBuilder: (context, _, _) => builder(context),
      ),
      builder: (context, child) => FluffyTheme(
        data: FluffyThemeData.fallback().copyWith(platform: platform),
        child: child ?? const SizedBox.shrink(),
      ),
      home: Builder(
        builder: (context) => GestureDetector(
          onTap: () => opener(context),
          child: const Text('open'),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

Rect _button(WidgetTester tester, String label) => tester.getRect(
  find.ancestor(of: find.text(label), matching: find.byType(Button)),
);

/// Cancel and the primary answer side by side at the card's trailing
/// end, each as wide as its label, not each centred in half the row.
void _expectTrailing(WidgetTester tester, String cancel, String primary) {
  final card = tester.getRect(find.byType(RoundCard).last);
  final cancelRect = _button(tester, cancel);
  final primaryRect = _button(tester, primary);

  expect(primaryRect.left - cancelRect.right, Spacing.d8);
  expect(card.right - primaryRect.right, lessThan(Spacing.d32));
  expect(cancelRect.width, lessThan(card.width * 0.4));
  expect(primaryRect.width, lessThan(card.width * 0.4));
}

void main() {
  for (final platform in [TargetPlatform.macOS, TargetPlatform.iOS]) {
    testWidgets('$platform: a radio options card puts its answers together '
        'at the trailing end, the primary off until an option is picked', (
      tester,
    ) async {
      String? picked;
      await _pumpApp(
        tester,
        platform: platform,
        opener: (context) async {
          picked = await RadioOptionsDialog.show<String>(
            context,
            title: 'Discard changes?',
            message: null,
            cancelText: 'Cancel',
            confirmText: 'Discard',
            values: const ['Staged', 'Unstaged'],
            itemLabelBuilder: (value) => value,
          );
        },
      );

      _expectTrailing(tester, 'Cancel', 'Discard');
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();
      expect(find.text('Discard'), findsOneWidget);

      await tester.tap(find.text('Unstaged'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();
      expect(picked, 'Unstaged');
    });

    testWidgets('$platform: a slider card puts its answers together at the '
        'trailing end', (tester) async {
      await _pumpApp(
        tester,
        platform: platform,
        opener: (context) => InputSliderDialog.show(
          context,
          title: 'Font size',
          cancelText: 'Cancel',
          confirmText: 'Apply',
          min: 9,
          max: 32,
        ),
      );

      _expectTrailing(tester, 'Cancel', 'Apply');
    });
  }
}
