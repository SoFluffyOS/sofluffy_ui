import 'package:flutter/widgets.dart';
import 'package:sofluffy_ui/sofluffy_ui.dart';

/// The theme a dialog takes: the app's, read in the dialog's own context so
/// it follows a light or dark flip while open, unless it was opened under a
/// theme of its own, such as a preview's.
abstract final class FluffyDialogTheme {
  /// Wraps [builder], the page of a dialog opened from [opener] into its
  /// [DialogNavigatorScope.routeOf] navigator, in [opener]'s theme only
  /// when that navigator doesn't carry the same one; else the page reads
  /// the app's theme as it changes.
  static WidgetBuilder follow(BuildContext opener, WidgetBuilder builder) {
    final route = DialogNavigatorScope.routeOf(opener);
    final navigator = Navigator.of(
      route.context,
      rootNavigator: route.useRootNavigator,
    );

    final openerTheme = opener.maybeFluffyTheme;
    final appTheme = navigator.context.maybeFluffyTheme;
    final isAppTheme = identical(openerTheme, appTheme);
    if (isAppTheme || openerTheme == null) {
      return builder;
    }

    return (_) => FluffyTheme(
      data: openerTheme,
      child: Builder(builder: builder),
    );
  }
}
