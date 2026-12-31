import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sofluffy_ui/sofluffy_ui.dart';

void main() {
  testWidgets('a screen reader names the field by its label, once', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      FluffyTheme(
        data: FluffyThemeData.fallback(),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: SizedBox(
              width: Spacing.d280,
              child: const InputText(label: 'PIN', obscureText: true),
            ),
          ),
        ),
      ),
    );

    expect(
      tester.getSemantics(find.byType(EditableText)),
      matchesSemantics(
        label: 'PIN',
        isTextField: true,
        isObscured: true,
        hasTapAction: true,
        isFocusable: true,
      ),
    );
    expect(find.bySemanticsLabel('PIN'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('aligns multiline hint with the first input line', (
    tester,
  ) async {
    await tester.pumpWidget(
      FluffyTheme(
        data: FluffyThemeData.fallback(),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: SizedBox(
              width: Spacing.d280,
              child: const InputText(
                hintText: 'First line\nSecond line',
                maxLines: 4,
              ),
            ),
          ),
        ),
      ),
    );

    final hintTop = tester.getTopLeft(find.text('First line\nSecond line')).dy;
    final inputTop = tester.getTopLeft(find.byType(EditableText)).dy;

    expect(hintTop, inputTop);
  });

  group('kind', () {
    Future<EditableText> pumpField(
      WidgetTester tester, {
      InputKind kind = InputKind.text,
      bool isPasswordField = false,
    }) async {
      await tester.pumpWidget(
        FluffyTheme(
          data: FluffyThemeData.fallback(),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Center(
              child: SizedBox(
                width: Spacing.d280,
                child: InputText(kind: kind, isPasswordField: isPasswordField),
              ),
            ),
          ),
        ),
      );
      return tester.widget<EditableText>(find.byType(EditableText));
    }

    testWidgets('text keeps autocorrect, suggestions and smart punctuation', (
      tester,
    ) async {
      final field = await pumpField(tester);

      expect(field.autocorrect, isTrue);
      expect(field.enableSuggestions, isTrue);
      expect(field.smartQuotesType, SmartQuotesType.enabled);
      expect(field.smartDashesType, SmartDashesType.enabled);
    });

    for (final kind in [InputKind.search, InputKind.code]) {
      testWidgets('${kind.name} types the text as is', (tester) async {
        final field = await pumpField(tester, kind: kind);

        expect(field.autocorrect, isFalse);
        expect(field.smartQuotesType, SmartQuotesType.disabled);
        expect(field.smartDashesType, SmartDashesType.disabled);
      });
    }

    testWidgets('search keeps suggestions, which join letters on Android', (
      tester,
    ) async {
      final field = await pumpField(tester, kind: InputKind.search);

      expect(field.enableSuggestions, isTrue);
    });

    testWidgets('code turns suggestions off', (tester) async {
      final field = await pumpField(tester, kind: InputKind.code);

      expect(field.enableSuggestions, isFalse);
    });

    testWidgets('search asks for the keyboard\'s Search key', (tester) async {
      final field = await pumpField(tester, kind: InputKind.search);

      expect(field.textInputAction, TextInputAction.search);
    });

    testWidgets('a password field never autocorrects', (tester) async {
      final field = await pumpField(tester, isPasswordField: true);

      expect(field.autocorrect, isFalse);
      expect(field.enableSuggestions, isFalse);
    });
  });

  for (final brightness in Brightness.values) {
    testWidgets('the system keyboard takes the ${brightness.name} theme', (
      tester,
    ) async {
      await tester.pumpWidget(
        FluffyTheme(
          data: FluffyThemeData.fallback().copyWith(brightness: brightness),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Center(
              child: SizedBox(width: Spacing.d280, child: const InputText()),
            ),
          ),
        ),
      );

      final field = tester.widget<EditableText>(find.byType(EditableText));
      expect(field.keyboardAppearance, brightness);
    });
  }
}
