import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sofluffy_ui/sofluffy_ui.dart';

Future<void> _pump(
  WidgetTester tester, {
  required DialogPresentation presentation,
  required TargetPlatform platform,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    FluffyTheme(
      data: FluffyThemeData.fallback().copyWith(platform: platform),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            key: const Key('actions'),
            width: 358,
            child: DialogPresentationScope(
              presentation: presentation,
              child: DialogActions(
                cancel: DialogActions.button(label: 'Cancel', onPressed: () {}),
                secondary: DialogActions.button(
                  label: 'Stop',
                  onPressed: () {},
                ),
                primary: DialogActions.button(
                  label: 'Keep',
                  isPrimary: true,
                  onPressed: () {},
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

Rect _button(WidgetTester tester, String label) => tester.getRect(
  find.ancestor(of: find.text(label), matching: find.byType(Button)),
);

void main() {
  testWidgets('in a sheet, a secondary answer sits just before the primary '
      'at the trailing edge, Cancel leading', (tester) async {
    await _pump(
      tester,
      presentation: DialogPresentation.sheet,
      platform: TargetPlatform.iOS,
    );

    final row = tester.getRect(find.byKey(const Key('actions')));
    final cancel = _button(tester, 'Cancel');
    final stop = _button(tester, 'Stop');
    final keep = _button(tester, 'Keep');
    expect(cancel.left, row.left);
    expect(keep.right, row.right);
    expect(keep.left - stop.right, Spacing.d8);
  });

  testWidgets('in a desktop card, the three sit in order at the end', (
    tester,
  ) async {
    await _pump(
      tester,
      presentation: DialogPresentation.card,
      platform: TargetPlatform.macOS,
    );

    final cancel = _button(tester, 'Cancel');
    final stop = _button(tester, 'Stop');
    final keep = _button(tester, 'Keep');
    expect(cancel.right, lessThan(stop.left));
    expect(stop.right, lessThan(keep.left));
    expect(keep.right, tester.getRect(find.byKey(const Key('actions'))).right);
  });
}
