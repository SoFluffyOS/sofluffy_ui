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
}
