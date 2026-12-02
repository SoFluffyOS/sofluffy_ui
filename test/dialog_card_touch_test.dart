import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sofluffy_ui/sofluffy_ui.dart';

void main() {
  late List<String> taps;

  setUp(() => taps = []);

  Future<void> pumpCard(
    WidgetTester tester, {
    required FluffyDensity density,
    required DialogPresentation presentation,
    bool withActions = true,
  }) => tester.pumpWidget(
    FluffyDensityScope(
      density: density,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery(
          data: const MediaQueryData(size: Size(800, 600)),
          child: FluffyTheme(
            data: FluffyThemeData.fallback().copyWith(
              platform: TargetPlatform.iOS,
            ),
            child: DialogPresentationScope(
              presentation: presentation,
              child: Align(
                alignment: Alignment.topCenter,
                child: SizedBox(
                  width: 360,
                  child: DialogCard(
                    title: const Text('Discard changes?'),
                    content: const Text('Your edits will be lost.'),
                    actions: [
                      if (withActions)
                        DialogActions(
                          cancel: DialogActions.button(
                            label: 'Cancel',
                            onPressed: () => taps.add('cancel'),
                          ),
                          primary: DialogActions.button(
                            label: 'Discard',
                            isPrimary: true,
                            onPressed: () => taps.add('discard'),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Rect buttonOf(WidgetTester tester, String label) => tester.getRect(
    find.ancestor(of: find.text(label), matching: find.byType(Tappable)).first,
  );

  for (final presentation in [
    DialogPresentation.sheet,
    DialogPresentation.card,
  ]) {
    group(presentation.name, () {
      testWidgets("under touch, the buttons keep a pointer's height and "
          'place', (tester) async {
        await pumpCard(
          tester,
          density: FluffyDensity.pointer,
          presentation: presentation,
        );
        final pointerCancel = buttonOf(tester, 'Cancel');
        final pointerDiscard = buttonOf(tester, 'Discard');
        final pointerSize = tester.getSize(find.byType(DialogCard));

        await pumpCard(
          tester,
          density: FluffyDensity.compactTouch,
          presentation: presentation,
        );

        expect(buttonOf(tester, 'Cancel'), pointerCancel);
        expect(buttonOf(tester, 'Discard'), pointerDiscard);
        expect(tester.getSize(find.byType(DialogCard)), pointerSize);
      });

      testWidgets('a tap above or below a button reaches it', (tester) async {
        await pumpCard(
          tester,
          density: FluffyDensity.compactTouch,
          presentation: presentation,
        );

        final cancel = buttonOf(tester, 'Cancel');
        final discard = buttonOf(tester, 'Discard');
        await tester.tapAt(cancel.topCenter - const Offset(0, 6));
        await tester.tapAt(discard.bottomCenter + const Offset(0, 6));

        expect(taps, ['cancel', 'discard']);
      });
    });
  }

  testWidgets("without actions, the card keeps its room below the content", (
    tester,
  ) async {
    await pumpCard(
      tester,
      density: FluffyDensity.pointer,
      presentation: DialogPresentation.card,
      withActions: false,
    );
    final card = tester.getRect(find.byType(RoundCard));
    final content = tester.getRect(find.text('Your edits will be lost.'));

    expect(card.bottom - content.bottom, Spacing.d24 + 1);
  });
}
