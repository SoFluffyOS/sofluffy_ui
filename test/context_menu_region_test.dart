import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sofluffy_ui/sofluffy_ui.dart';

void main() {
  Widget app(Widget child) => FluffyTheme(
    data: FluffyThemeData.fallback(),
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: Overlay(
        initialEntries: [OverlayEntry(builder: (_) => Center(child: child))],
      ),
    ),
  );

  for (final (name, keys) in [
    ('the Menu key', [LogicalKeyboardKey.contextMenu]),
    ('Shift+F10', [LogicalKeyboardKey.shift, LogicalKeyboardKey.f10]),
  ]) {
    testWidgets('$name opens the menu of what has focus', (tester) async {
      final focus = FocusNode();
      addTearDown(focus.dispose);
      await tester.pumpWidget(
        app(
          ContextMenuRegion(
            entries: [MenuEntry(label: 'Desktop', onSelected: () {})],
            child: Focus(
              focusNode: focus,
              child: const SizedBox(width: 200, height: 40),
            ),
          ),
        ),
      );
      focus.requestFocus();
      await tester.pump();
      expect(find.text('Desktop'), findsNothing);

      for (final key in keys) {
        await tester.sendKeyDownEvent(key);
      }
      for (final key in keys.reversed) {
        await tester.sendKeyUpEvent(key);
      }
      await tester.pumpAndSettle();

      expect(find.text('Desktop'), findsOneWidget);
    });
  }

  testWidgets('a menu opened from the keyboard is walked with the arrows, '
      'Enter picks, Escape closes', (tester) async {
    final focus = FocusNode();
    addTearDown(focus.dispose);
    final picked = <String>[];
    await tester.pumpWidget(
      app(
        ContextMenuRegion(
          entries: [
            MenuEntry(label: 'Open', onSelected: () => picked.add('Open')),
            MenuEntry(label: 'Pin', onSelected: () => picked.add('Pin')),
          ],
          child: Focus(
            focusNode: focus,
            child: const SizedBox(width: 200, height: 40),
          ),
        ),
      ),
    );
    focus.requestFocus();
    await tester.pump();

    await tester.sendKeyEvent(LogicalKeyboardKey.contextMenu);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();

    expect(picked, ['Pin']);
    expect(find.text('Open'), findsNothing);

    await tester.sendKeyEvent(LogicalKeyboardKey.contextMenu);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    expect(find.text('Open'), findsNothing);
    expect(picked, ['Pin']);
  });
}
