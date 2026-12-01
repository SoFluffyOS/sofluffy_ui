import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:sofluffy_ui/sofluffy_ui.dart';

class InputTextDialog {
  /// Asks for one line of text; [kind] says what it holds, such as
  /// [InputKind.code] for a branch or file name, typed as is. A card in
  /// the middle, or a sheet where a [DialogPresenter] asks for one.
  static Future<String?> show(
    BuildContext context, {
    required String title,
    required String labelText,
    String? hintText,
    required String cancelText,
    required String confirmText,
    String initialValue = '',
    String barrierLabel = 'Dismiss',
    InputKind kind = InputKind.text,
  }) async {
    // A prefilled value starts selected, so typing replaces it.
    final TextEditingController controller = TextEditingController.fromValue(
      TextEditingValue(
        text: initialValue,
        selection: TextSelection(
          baseOffset: 0,
          extentOffset: initialValue.length,
        ),
      ),
    );
    final focusNode = FocusNode(debugLabel: 'InputTextDialog');

    try {
      return await DialogCard.show<String>(
        context,
        barrierDismissible: false,
        barrierLabel: barrierLabel,
        builder: (context) {
          void confirm() => context.navigator.pop(controller.text);

          return CallbackShortcuts(
            bindings: {
              const SingleActivator(LogicalKeyboardKey.enter): confirm,
              const SingleActivator(LogicalKeyboardKey.numpadEnter): confirm,
            },
            child: DialogCard(
              title: Text(title),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _AutofocusInput(
                    focusNode: focusNode,
                    child: InputText(
                      controller: controller,
                      focusNode: focusNode,
                      label: labelText,
                      hintText: hintText,
                      kind: kind,
                      onSubmitted: (_) => confirm(),
                    ),
                  ),
                ],
              ),
              actions: [
                DialogActions(
                  cancel: DialogActions.button(
                    label: cancelText,
                    onPressed: () => context.navigator.pop(),
                  ),
                  primary: DialogActions.button(
                    label: confirmText,
                    isPrimary: true,
                    onPressed: confirm,
                  ),
                ),
              ],
            ),
          );
        },
      );
    } finally {
      controller.dispose();
      focusNode.dispose();
    }
  }
}

/// Puts the cursor in the dialog's field when it opens, so the user can
/// type straight away.
class _AutofocusInput extends StatefulWidget {
  const _AutofocusInput({required this.focusNode, required this.child});

  final FocusNode focusNode;
  final Widget child;

  @override
  State<_AutofocusInput> createState() => _AutofocusInputState();
}

class _AutofocusInputState extends State<_AutofocusInput> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.focusNode.requestFocus();
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
