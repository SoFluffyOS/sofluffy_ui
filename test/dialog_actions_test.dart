import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sofluffy_ui/sofluffy_ui.dart';

Future<void> _pump(
  WidgetTester tester, {
  required DialogPresentation presentation,
  required TargetPlatform platform,
}) async {
  tester.view.physicalSize = const Size(640, 844);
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
            width: 600,
            child: DialogPresentationScope(
              presentation: presentation,
              child: DialogActions(
                cancel: DialogActions.button(label: 'Cancel', onPressed: () {}),
                secondary: DialogActions.button(
                  label: 'Stop All',
                  onPressed: () {},
                ),
                primary: DialogActions.button(
                  label: 'Keep Running',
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
    final stop = _button(tester, 'Stop All');
    final keep = _button(tester, 'Keep Running');
    expect(cancel.left, row.left);
    expect(keep.right, row.right);
    expect(keep.left - stop.right, Spacing.d8);
    for (final label in ['Cancel', 'Stop All', 'Keep Running']) {
      final text = tester.renderObject<RenderParagraph>(
        find.descendant(of: find.text(label), matching: find.byType(RichText)),
      );
      expect(text.didExceedMaxLines, isFalse, reason: '$label in full');
    }
  });

  for (final platform in [TargetPlatform.macOS, TargetPlatform.iOS]) {
    testWidgets('$platform: in a card, the three sit together, in order, '
        'at the end', (tester) async {
      await _pump(
        tester,
        presentation: DialogPresentation.card,
        platform: platform,
      );

      final cancel = _button(tester, 'Cancel');
      final stop = _button(tester, 'Stop All');
      final keep = _button(tester, 'Keep Running');
      expect(stop.left - cancel.right, Spacing.d8);
      expect(keep.left - stop.right, Spacing.d8);
      expect(
        keep.right,
        tester.getRect(find.byKey(const Key('actions'))).right,
      );
    });
  }
}
