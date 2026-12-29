import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:sofluffy_ui/sofluffy_ui.dart';

enum ConfirmAction { positive, negative, dismiss }

class ConfirmDialog {
  /// Asks [title], with [negativeText] and [positiveText] to answer: a
  /// card in the middle, or a sheet where a [DialogPresenter] asks for
  /// one, as on a phone. [isDestructive] draws [positiveText] in red, for
  /// an answer that deletes or discards.
  static Future<ConfirmAction> show(
    BuildContext context, {
    required String title,
    String? message,
    required String negativeText,
    required String positiveText,
    bool isDestructive = false,
    bool barrierDismissible = true,
    String barrierLabel = 'Dismiss',
  }) async {
    final result = await DialogCard.show<ConfirmAction>(
      context,
      barrierDismissible: barrierDismissible,
      barrierLabel: barrierLabel,
      builder: (context) {
        void answer(ConfirmAction action) => context.navigator.pop(action);

        return CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.enter): () =>
                answer(ConfirmAction.positive),
            const SingleActivator(LogicalKeyboardKey.numpadEnter): () =>
                answer(ConfirmAction.positive),
          },
          child: Focus(
            autofocus: true,
            child: DialogCard(
              title: Text(title),
              content: switch (message) {
                final m? when m.isNotEmpty => DialogScrollArea(child: Text(m)),
                _ => null,
              },
              actions: [
                DialogActions(
                  cancel: DialogActions.button(
                    label: negativeText,
                    onPressed: () => answer(ConfirmAction.negative),
                  ),
                  primary: DialogActions.button(
                    label: positiveText,
                    isPrimary: true,
                    isDestructive: isDestructive,
                    onPressed: () => answer(ConfirmAction.positive),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    return result ?? ConfirmAction.dismiss;
  }
}
