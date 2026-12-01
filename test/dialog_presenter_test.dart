import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sofluffy_ui/sofluffy_ui.dart';

const _sheetKey = Key('sheet');

/// Shows a dialog as a plain sheet along the bottom, as an app's own
/// sheet would.
Future<T?> _showSheet<T>(
  BuildContext context,
  WidgetBuilder builder, {
  required DialogPresentation presentation,
  required bool isDismissible,
}) => Navigator.of(context).push<T>(
  PageRouteBuilder<T>(
    opaque: false,
    pageBuilder: (_, _, _) => Align(
      alignment: Alignment.bottomCenter,
      child: DialogPresentationScope(
        presentation: presentation,
        child: SizedBox(
          key: _sheetKey,
          width: 390,
          child: Builder(builder: builder),
        ),
      ),
    ),
  ),
);

Future<void> _open(
  WidgetTester tester, {
  required DialogPresentation presentation,
  TargetPlatform platform = TargetPlatform.android,
  bool isDestructive = false,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    FluffyTheme(
      data: FluffyThemeData.fallback().copyWith(platform: platform),
      child: WidgetsApp(
        color: const Color(0xFF000000),
        pageRouteBuilder: <T>(settings, builder) => PageRouteBuilder<T>(
          settings: settings,
          pageBuilder: (context, _, _) => builder(context),
        ),
        home: DialogPresenter(
          presentationOf: (_) => presentation,
          showSheet: _showSheet,
          child: Builder(
            builder: (context) => GestureDetector(
              onTap: () => ConfirmDialog.show(
                context,
                title: 'Discard changes?',
                negativeText: 'Cancel',
                positiveText: 'Discard',
                isDestructive: isDestructive,
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a presenter asking for a sheet shows a confirmation in one, '
      'without a card of its own', (tester) async {
    await _open(tester, presentation: DialogPresentation.sheet);

    expect(
      find.descendant(
        of: find.byKey(_sheetKey),
        matching: find.text('Discard changes?'),
      ),
      findsOneWidget,
    );
    expect(find.byType(RoundCard), findsNothing);
  });

  testWidgets("a sheet's actions put Cancel leading and the primary "
      'trailing', (tester) async {
    await _open(tester, presentation: DialogPresentation.sheet);

    final sheet = tester.getRect(find.byKey(_sheetKey));
    final cancel = tester.getRect(
      find.ancestor(of: find.text('Cancel'), matching: find.byType(Button)),
    );
    final discard = tester.getRect(
      find.ancestor(of: find.text('Discard'), matching: find.byType(Button)),
    );
    expect(cancel.left, lessThan(sheet.left + Spacing.d40));
    expect(discard.right, greaterThan(sheet.right - Spacing.d40));
  });

  Color fillOf(WidgetTester tester, String label) {
    final container = tester.widget<AnimatedContainer>(
      find.descendant(
        of: find.ancestor(of: find.text(label), matching: find.byType(Button)),
        matching: find.byType(AnimatedContainer),
      ),
    );
    final decoration = container.decoration as ShapeDecoration?;
    return decoration?.color ?? const Color(0x00000000);
  }

  testWidgets('a destructive confirmation fills its answer red, in a sheet '
      'and in a card', (tester) async {
    for (final presentation in DialogPresentation.values) {
      await _open(tester, presentation: presentation, isDestructive: true);

      expect(fillOf(tester, 'Discard'), FluffyColors.destructive);
      final label = tester.widget<Text>(find.text('Discard'));
      expect(label.style?.color, FluffyColors.white);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('any other confirmation keeps the accent', (tester) async {
    await _open(tester, presentation: DialogPresentation.card);

    expect(
      fillOf(tester, 'Discard'),
      FluffyThemeData.fallback().colors.primary,
    );
  });

  testWidgets('a presenter asking for a card keeps the card', (tester) async {
    await _open(tester, presentation: DialogPresentation.card);

    expect(find.byKey(_sheetKey), findsNothing);
    expect(find.byType(RoundCard), findsOneWidget);
  });

  testWidgets('the answer comes back from a sheet', (tester) async {
    late Future<ConfirmAction> answer;
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      FluffyTheme(
        data: FluffyThemeData.fallback(),
        child: WidgetsApp(
          color: const Color(0xFF000000),
          pageRouteBuilder: <T>(settings, builder) => PageRouteBuilder<T>(
            settings: settings,
            pageBuilder: (context, _, _) => builder(context),
          ),
          home: DialogPresenter(
            presentationOf: (_) => DialogPresentation.sheet,
            showSheet: _showSheet,
            child: Builder(
              builder: (context) => GestureDetector(
                onTap: () => answer = ConfirmDialog.show(
                  context,
                  title: 'Discard changes?',
                  negativeText: 'Cancel',
                  positiveText: 'Discard',
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();

    expect(await answer, ConfirmAction.positive);
  });
}
