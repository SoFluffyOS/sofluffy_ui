import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sofluffy_ui/sofluffy_ui.dart';

void main() {
  Future<void> openIn(
    WidgetTester tester,
    Size size,
    void Function(BuildContext context) open,
  ) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    late BuildContext opener;
    await tester.pumpWidget(
      FluffyTheme(
        data: FluffyThemeData.fallback(),
        child: WidgetsApp(
          color: const Color(0xFF000000),
          onGenerateRoute: (settings) => PageRouteBuilder<void>(
            pageBuilder: (context, _, _) {
              opener = context;
              return const SizedBox.expand();
            },
          ),
        ),
      ),
    );
    open(opener);
    await tester.pumpAndSettle();
  }

  final branches = [
    for (var index = 0; index < 80; index++) 'feature/branch-$index',
  ].join('\n');

  testWidgets(
    'a long message scrolls to its end between the title and the buttons',
    (tester) async {
      ConfirmAction? answer;
      await openIn(tester, const Size(640, 480), (context) async {
        answer = await ConfirmDialog.show(
          context,
          title: 'Delete branches?',
          message: branches,
          negativeText: 'Cancel',
          positiveText: 'Delete',
        );
      });

      expect(tester.takeException(), isNull);
      final title = tester.getRect(find.text('Delete branches?'));
      final button = tester.getRect(find.text('Delete'));
      expect(button.bottom, lessThan(480));

      await tester.drag(find.byType(DialogScrollArea), const Offset(0, -5000));
      await tester.pumpAndSettle();
      final message = tester.getRect(find.text(branches));
      expect(message.bottom, lessThanOrEqualTo(button.top));
      expect(tester.getRect(find.text('Delete branches?')), title);

      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(answer, ConfirmAction.positive);
    },
    variant: TargetPlatformVariant.desktop(),
  );

  testWidgets(
    'shows one scrollbar, beside the text',
    (tester) async {
      await openIn(
        tester,
        const Size(640, 480),
        (context) =>
            ContentDialog.show(context, content: branches, positiveText: 'OK'),
      );

      final bar = find.byType(RawScrollbar);
      expect(bar, findsOneWidget);
      expect(tester.widget<RawScrollbar>(bar).thumbVisibility, isTrue);
      expect(
        tester.getRect(find.text(branches)).right,
        lessThanOrEqualTo(tester.getRect(bar).right - Spacing.d12),
      );
    },
    variant: TargetPlatformVariant.only(TargetPlatform.macOS),
  );

  testWidgets(
    'shows no scrollbar where all of the text fits',
    (tester) async {
      await openIn(
        tester,
        const Size(640, 480),
        (context) =>
            ContentDialog.show(context, content: 'Short', positiveText: 'OK'),
      );

      final bar = tester.widget<RawScrollbar>(find.byType(RawScrollbar));
      expect(bar.thumbVisibility, isFalse);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.macOS),
  );
}
