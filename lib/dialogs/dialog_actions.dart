import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:sofluffy_ui/sofluffy_ui.dart';

/// A dialog's buttons, placed for how it was presented: in a desktop's
/// card, [cancel] and [primary] side by side at the trailing end; in a
/// card on a phone or a tablet, sharing the width; in a sheet, [cancel]
/// at the leading edge and [primary] at the trailing one. A [secondary]
/// answer sits just before [primary].
class DialogActions extends StatelessWidget {
  const DialogActions({
    super.key,
    required this.primary,
    this.cancel,
    this.secondary,
  });

  /// The one filled button, which does what the dialog asks.
  final Widget primary;

  /// The button that leaves things as they are, such as Cancel.
  final Widget? cancel;

  /// Another answer besides [primary], drawn as a ghost button, such as
  /// Stop beside Keep Running.
  final Widget? secondary;

  /// A dialog's button labelled [label]: filled when [isPrimary], in red
  /// when it also [isDestructive] (it deletes or discards), else a ghost
  /// one.
  static Widget button({
    Key? key,
    required String label,
    required VoidCallback onPressed,
    bool isPrimary = false,
    bool isDestructive = false,
  }) => Button(
    key: key,
    variant: switch ((isPrimary, isDestructive)) {
      (true, true) => ButtonVariant.destructive,
      (true, false) => ButtonVariant.primary,
      (false, _) => ButtonVariant.ghost,
    },
    tooltip: label,
    label: label,
    mainAxisSize: MainAxisSize.min,
    padding: EdgeInsets.symmetric(
      horizontal: Spacing.d16,
      vertical: Spacing.d8,
    ),
    onPressed: onPressed,
  );

  @override
  Widget build(BuildContext context) {
    final cancel = this.cancel;
    final secondary = this.secondary;
    final isSheet = DialogPresentationScope.of(context).isSheet;
    if (isSheet && secondary != null) {
      // The answers after Cancel keep their widths, and stack where they
      // don't fit beside each other.
      return Row(
        children: [
          if (cancel != null) ...[cancel, Spacing.h12],
          Expanded(
            child: OverflowBar(
              spacing: Spacing.d8,
              overflowSpacing: Spacing.d8,
              alignment: MainAxisAlignment.end,
              overflowAlignment: OverflowBarAlignment.end,
              children: [secondary, primary],
            ),
          ),
        ],
      );
    }

    if (isSheet) {
      return Row(
        mainAxisAlignment: switch (cancel) {
          null => MainAxisAlignment.end,
          _ => MainAxisAlignment.spaceBetween,
        },
        children: [
          if (cancel != null) ...[Flexible(child: cancel), Spacing.h12],
          Flexible(child: primary),
        ],
      );
    }

    final isDesktop = switch (context.maybeFluffyTheme?.platform ??
        defaultTargetPlatform) {
      TargetPlatform.macOS ||
      TargetPlatform.windows ||
      TargetPlatform.linux => true,
      _ => false,
    };
    if (isDesktop) {
      return Wrap(
        alignment: WrapAlignment.end,
        spacing: Spacing.d8,
        runSpacing: Spacing.d8,
        children: [?cancel, ?secondary, primary],
      );
    }

    return Row(
      children: [
        if (cancel != null) ...[Expanded(child: cancel), Spacing.h8],
        if (secondary != null) ...[Expanded(child: secondary), Spacing.h8],
        Expanded(child: primary),
      ],
    );
  }
}
