import 'package:flutter/widgets.dart';

/// How a modal dialog comes up: a card in the middle for a pointer or a
/// roomy touch screen, a sheet from the bottom on a compact one.
enum DialogPresentation {
  /// A card in the middle of the window, as on a desktop.
  card,

  /// A sheet from the bottom with a grabber, as tall as its content and
  /// dragged up to fill the screen: a dialog on a phone.
  sheet,

  /// The whole screen: a tool kept open, such as Settings, on a phone.
  fullScreen,

  /// A sheet as tall as the screen, in the middle of a wide one: a tool
  /// kept open, such as Settings, on an iPad.
  fullHeightSheet;

  /// Whether it comes up from the bottom of the screen.
  bool get isSheet => this != DialogPresentation.card;
}

/// Tells a dialog's content how it was presented, so it can draw as a
/// sheet does: no card of its own, Cancel leading and the primary action
/// trailing.
class DialogPresentationScope extends InheritedWidget {
  const DialogPresentationScope({
    super.key,
    required this.presentation,
    required super.child,
  });

  final DialogPresentation presentation;

  /// The presentation of the dialog [context] is in; a card outside one.
  static DialogPresentation of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<DialogPresentationScope>()
          ?.presentation ??
      DialogPresentation.card;

  @override
  bool updateShouldNotify(DialogPresentationScope oldWidget) =>
      oldWidget.presentation != presentation;
}
