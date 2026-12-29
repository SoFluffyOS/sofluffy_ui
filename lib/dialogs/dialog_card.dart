import 'package:flutter/widgets.dart';
import 'package:sofluffy_ui/sofluffy_ui.dart';

/// A dialog's title, content and actions on a card of its own, in the
/// middle of the screen; shown as a sheet, as a [DialogPresenter] may
/// show it on a phone, the same without the card.
class DialogCard extends StatelessWidget {
  final Widget? title;
  final Widget? content;
  final List<Widget>? actions;
  final EdgeInsetsGeometry? contentPadding;
  final double? maxWidth;
  final double? maxHeight;

  const DialogCard({
    super.key,
    this.title,
    this.content,
    this.actions,
    this.contentPadding,
    this.maxWidth,
    this.maxHeight,
  });

  /// The radius of its corners, and of every other dialog's card.
  static double get radius => Spacing.d16;

  /// Shows [builder]'s dialog, one that draws its own card such as a
  /// [DialogCard], from [context]: in the window's navigator under a
  /// [DialogNavigatorScope], as a sheet where a [DialogPresenter] above
  /// asks for one, else as a card in the middle. Tapping outside or
  /// dragging the sheet away closes it when [barrierDismissible].
  static Future<T?> show<T>(
    BuildContext context, {
    required WidgetBuilder builder,
    bool barrierDismissible = true,
    String barrierLabel = 'Dismiss',
  }) {
    final themed = FluffyDialogTheme.follow(context, builder);

    final presenter = DialogPresenter.maybeOf(context);
    final presentation = switch (presenter) {
      final presenter? => presenter.presentationOf(context),
      null => DialogPresentation.card,
    };
    if (presenter != null && presentation.isSheet) {
      return presenter.showSheet<T>(
        context,
        themed,
        presentation: presentation,
        isDismissible: barrierDismissible,
      );
    }

    final route = DialogNavigatorScope.routeOf(context);
    return showGeneralDialog<T>(
      context: route.context,
      useRootNavigator: route.useRootNavigator,
      barrierDismissible: barrierDismissible,
      barrierLabel: barrierLabel,
      barrierColor: FluffyColors.barrier,
      transitionDuration: FluffyDurations.dialogTransition,
      transitionBuilder: (context, animation, _, child) =>
          FluffyDialogTransition(animation: animation, child: child),
      pageBuilder: (dialogContext, _, _) => themed(dialogContext),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (DialogPresentationScope.of(context).isSheet) {
      return Padding(
        padding: EdgeInsets.fromLTRB(Spacing.d20, Spacing.d4, Spacing.d20, 0),
        child: _buildBody(
          context,
          actionsGap: Spacing.v24,
          bottomInset: Spacing.d20,
        ),
      );
    }

    final theme = context.fluffyTheme;
    final isDark = context.isDark;
    final isDesktop = switch (context.fluffyTargetPlatform) {
      TargetPlatform.macOS ||
      TargetPlatform.windows ||
      TargetPlatform.linux => true,
      _ => false,
    };

    final scaffoldBg = switch (isDark) {
      true => theme.colors.neutral7,
      false => theme.colors.neutral1,
    };
    final borderColor = switch (isDark) {
      true => theme.colors.neutral5,
      false => theme.colors.neutral3,
    };
    final screenSize = MediaQuery.sizeOf(context);
    final inset = Spacing.d24;

    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: switch (isDesktop) {
            true => Spacing.d32,
            false => Spacing.d16,
          },
          vertical: switch (isDesktop) {
            true => Spacing.d40,
            false => Spacing.d24,
          },
        ),
        child: RoundCard(
          borderRadius: radius,
          padding: EdgeInsets.fromLTRB(inset, inset, inset, 0),
          color: scaffoldBg,
          borderColor: borderColor,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minWidth: switch (isDesktop) {
                true => Spacing.d320,
                false => Spacing.d280,
              },
              maxWidth: switch (maxWidth) {
                final w? => w,
                null => switch (isDesktop) {
                  true => Spacing.d360,
                  false => Spacing.d360,
                },
              },
              maxHeight:
                  switch (maxHeight) {
                    final h? => h,
                    null => screenSize.height * 0.85,
                  } +
                  inset,
            ),
            child: _buildBody(
              context,
              actionsGap: switch (isDesktop) {
                true => Spacing.v16,
                false => Spacing.v24,
              },
              bottomInset: inset,
            ),
          ),
        ),
      ),
    );
  }

  /// The title, content and actions, [actionsGap] above the actions and
  /// [bottomInset] below everything.
  ///
  /// The actions, with the room above and below them, sit in a
  /// [TouchScope]: a finger's buttons keep a pointer's height, and take the
  /// taps around them.
  Widget _buildBody(
    BuildContext context, {
    required Widget actionsGap,
    required double bottomInset,
  }) {
    final theme = context.fluffyTheme;
    final isDark = context.isDark;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title case final heading?) ...[
          DefaultTextStyle(
            style: theme.typography.headline6.copyWith(
              color: switch (isDark) {
                true => theme.colors.neutral1,
                false => theme.colors.neutral7,
              },
              fontWeight: FontWeight.w600,
            ),
            child: heading,
          ),
          Spacing.v16,
        ],
        if (content case final body?) ...[
          Flexible(
            child: Padding(
              padding: switch (contentPadding) {
                final pad? => pad,
                null => EdgeInsets.zero,
              },
              child: DefaultTextStyle(
                style: theme.typography.base2.copyWith(
                  color: switch (isDark) {
                    true => theme.colors.neutral1,
                    false => theme.colors.neutral7,
                  },
                ),
                child: body,
              ),
            ),
          ),
        ],
        switch (actions) {
          final buttons? when buttons.isNotEmpty => TouchScope(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                actionsGap,
                ...buttons,
                SizedBox(height: bottomInset),
              ],
            ),
          ),
          _ => SizedBox(height: bottomInset),
        },
      ],
    );
  }
}
