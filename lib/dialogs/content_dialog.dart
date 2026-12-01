import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:sofluffy_ui/sofluffy_ui.dart';

class ContentDialog {
  /// Shows [content], as HTML with [useHtmlWidget], with up to three
  /// buttons: [negativeText] and [positiveText] side by side, and
  /// [neutralText] under them, which only closes it. A card in the
  /// middle, or a sheet where a [DialogPresenter] asks for one.
  static Future<ConfirmAction> show(
    BuildContext context, {
    String? title,
    required String content,
    String? negativeText,
    String? positiveText,
    String? neutralText,
    bool useHtmlWidget = false,
    String barrierLabel = 'Dismiss',
  }) async {
    final controller = ScrollController();
    try {
      final result = await DialogCard.show<ConfirmAction>(
        context,
        barrierLabel: barrierLabel,
        builder: (context) {
          void answer(ConfirmAction action) => context.navigator.pop(action);
          void close() => context.navigator.pop();
          void submitPrimaryAction() {
            if (positiveText != null) {
              answer(ConfirmAction.positive);
              return;
            }
            if (neutralText != null) {
              close();
            }
          }

          final negative = switch (negativeText) {
            final label? => DialogActions.button(
              label: label,
              onPressed: () => answer(ConfirmAction.negative),
            ),
            null => null,
          };
          final positive = switch (positiveText) {
            final label? => DialogActions.button(
              label: label,
              isPrimary: true,
              onPressed: () => answer(ConfirmAction.positive),
            ),
            null => null,
          };
          final neutral = switch (neutralText) {
            final label? => DialogActions.button(
              label: label,
              isPrimary: true,
              onPressed: close,
            ),
            null => null,
          };

          return CallbackShortcuts(
            bindings: {
              const SingleActivator(LogicalKeyboardKey.enter):
                  submitPrimaryAction,
              const SingleActivator(LogicalKeyboardKey.numpadEnter):
                  submitPrimaryAction,
            },
            child: Focus(
              autofocus: true,
              child: DialogCard(
                title: switch (title) {
                  final t? => Text(t),
                  null => null,
                },
                content: RawScrollbar(
                  controller: controller,
                  child: SingleChildScrollView(
                    controller: controller,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        switch (useHtmlWidget) {
                          true => HtmlWidget(content),
                          false => Text(content),
                        },
                      ],
                    ),
                  ),
                ),
                actions: [
                  switch ((positive, negative)) {
                    (final primary?, final cancel) => DialogActions(
                      cancel: cancel,
                      primary: primary,
                    ),
                    (null, final cancel?) => DialogActions(primary: cancel),
                    (null, null) => null,
                  },
                  if ((positive ?? negative) != null && neutral != null)
                    Spacing.v8,
                  if (neutral != null) DialogActions(primary: neutral),
                ].nonNulls.toList(),
              ),
            ),
          );
        },
      );

      return result ?? ConfirmAction.dismiss;
    } finally {
      controller.dispose();
    }
  }
}
