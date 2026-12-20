import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sofluffy_ui/sofluffy_ui.dart';

void main() {
  late List<String> picked;
  setUp(() => picked = []);

  Widget app() => FluffyTheme(
    data: FluffyThemeData.fallback(),
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: Overlay(
        initialEntries: [
          OverlayEntry(
            builder: (_) => Align(
              alignment: const Alignment(-.5, -.8),
              child: MenuButton(
                icon: const IconData(0x2026),
                tooltip: 'More',
                entries: [
                  MenuEntry(
                    label: 'Refresh',
                    onSelected: () => picked.add('r'),
                  ),
                  MenuEntry(
                    label: 'View',
                    children: [
                      MenuEntry(
                        label: 'Large icons',
                        onSelected: () => picked.add('large'),
                      ),
                      MenuEntry(
                        label: 'Medium icons',
                        checked: true,
                        onSelected: () => picked.add('medium'),
                      ),
                    ],
                  ),
                  MenuEntry(
                    label: 'Settings',
                    onSelected: () => picked.add('s'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );

  /// The fill drawn behind a row, null when it has none.
  Color? fill(WidgetTester tester, String label) {
    final box = tester.widget<DecoratedBox>(
      find
          .ancestor(of: find.text(label), matching: find.byType(DecoratedBox))
          .first,
    );
    return (box.decoration as ShapeDecoration).color;
  }

  Future<TestGesture> open(WidgetTester tester) async {
    await tester.pumpWidget(app());
    await tester.tap(find.byType(MenuButton));
    await tester.pumpAndSettle();
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    return mouse;
  }

  testWidgets('the row under the pointer is filled with the accent, its '
      'corners nested in the card\'s', (tester) async {
    final mouse = await open(tester);
    expect(fill(tester, 'Refresh'), isNull);
    await mouse.moveTo(tester.getCenter(find.text('Refresh')));
    await tester.pump();
    await tester.pump();
    expect(fill(tester, 'Refresh'), FluffyThemeData.fallback().colors.primary);

    await mouse.moveTo(tester.getCenter(find.text('Settings')));
    await tester.pump();
    await tester.pump();
    expect(fill(tester, 'Refresh'), isNull, reason: 'one highlight at a time');
    expect(fill(tester, 'Settings'), isNotNull);
    final row = tester.widget<DecoratedBox>(
      find
          .ancestor(
            of: find.text('Settings'),
            matching: find.byType(DecoratedBox),
          )
          .first,
    );
    final shape = (row.decoration as ShapeDecoration).shape;
    expect(
      (shape as RoundedSuperellipseBorder).borderRadius,
      BorderRadius.circular(7),
      reason: 'the card\'s 12 less its 5-point inset',
    );
  });

  testWidgets('resting on an entry opens its submenu beside it, and a pick '
      'there runs and closes every menu', (tester) async {
    final mouse = await open(tester);
    await mouse.moveTo(tester.getCenter(find.text('View')));
    await tester.pump();
    expect(find.text('Large icons'), findsNothing, reason: 'not at once');
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Large icons'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Large icons')).dx,
      greaterThan(tester.getTopRight(find.text('View')).dx),
      reason: 'it opens to the right',
    );

    await mouse.moveTo(tester.getCenter(find.text('Large icons')));
    await tester.pump();
    expect(
      fill(tester, 'View'),
      isNotNull,
      reason: 'its row stays marked while the pointer is in it',
    );
    await tester.tap(find.text('Large icons'));
    await tester.pumpAndSettle();
    expect(picked, ['large']);
    expect(find.text('View'), findsNothing);
  });

  testWidgets('→ opens a submenu on its first entry, ← goes back, and a ✓ '
      'marks the chosen one', (tester) async {
    await open(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(fill(tester, 'Large icons'), isNotNull);
    expect(
      find.bySemanticsLabel('Medium icons'),
      findsOneWidget,
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('Medium icons')),
      isSemantics(isSelected: true),
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    expect(find.text('Large icons'), findsNothing);
    expect(fill(tester, 'View'), isNotNull, reason: 'the keys are back on it');

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(picked, ['medium']);
  });
}
