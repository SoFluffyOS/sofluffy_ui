import 'package:flutter/widgets.dart';
import 'package:sofluffy_ui/sofluffy_ui.dart';

/// Shows [builder]'s dialog from [context] as [presentation], a sheet:
/// dragged down and away when [isDismissible].
typedef DialogSheetShower =
    Future<T?> Function<T>(
      BuildContext context,
      WidgetBuilder builder, {
      required DialogPresentation presentation,
      required bool isDismissible,
    });

/// Decides how the dialogs opened under it come up, such as
/// [ConfirmDialog], [InputTextDialog] and others shown with
/// [DialogCard.show]: an app puts one above its screens to show them as
/// sheets where its screen calls for one, as on a phone. Without one,
/// they come up as a card in the middle.
class DialogPresenter extends InheritedWidget {
  const DialogPresenter({
    super.key,
    required this.presentationOf,
    required this.showSheet,
    required super.child,
  });

  /// How a dialog opened from a context comes up.
  final DialogPresentation Function(BuildContext context) presentationOf;

  /// Shows a dialog as a sheet, where [presentationOf] asks for one.
  final DialogSheetShower showSheet;

  /// The presenter above [context], or null where dialogs show as cards.
  static DialogPresenter? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<DialogPresenter>();

  @override
  bool updateShouldNotify(DialogPresenter oldWidget) =>
      oldWidget.presentationOf != presentationOf ||
      oldWidget.showSheet != showSheet;
}
