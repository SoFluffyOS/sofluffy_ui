import 'package:flutter/widgets.dart';
import 'package:sofluffy_ui/sofluffy_ui.dart';

/// The part of a dialog between its title and its buttons, which scrolls
/// once the dialog has no room for all of it, so a long list never pushes
/// the buttons away. Place it in a [Flexible] of the dialog's [Column], as
/// [DialogCard] does with its content.
///
/// While it scrolls, its scrollbar stays in view under a pointer, in a
/// strip of its own beside [child].
class DialogScrollArea extends StatefulWidget {
  const DialogScrollArea({super.key, required this.child});

  final Widget child;

  @override
  State<DialogScrollArea> createState() => _DialogScrollAreaState();
}

class _DialogScrollAreaState extends State<DialogScrollArea> {
  final _controller = ScrollController();
  bool _scrolls = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool _onMetricsChanged(ScrollMetricsNotification notification) {
    if (notification.depth != 0) {
      return false;
    }

    final scrolls = notification.metrics.maxScrollExtent > 0;
    if (scrolls != _scrolls) {
      setState(() => _scrolls = scrolls);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final isPointer = switch (context.fluffyTargetPlatform) {
      TargetPlatform.macOS ||
      TargetPlatform.windows ||
      TargetPlatform.linux => true,
      _ => false,
    };
    final showsBar = isPointer && _scrolls;
    final colors = context.fluffyTheme.colors;
    final textColor = switch (context.isDark) {
      true => colors.neutral1,
      false => colors.neutral7,
    };

    return NotificationListener<ScrollMetricsNotification>(
      onNotification: _onMetricsChanged,
      child: RawScrollbar(
        controller: _controller,
        thumbVisibility: showsBar,
        thickness: Spacing.d6,
        radius: Radius.circular(Spacing.d3),
        minThumbLength: Spacing.d32,
        thumbColor: textColor.withValues(alpha: 0.25),
        child: ScrollConfiguration(
          // The scrollbar above is the only one.
          behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
          child: SingleChildScrollView(
            controller: _controller,
            padding: EdgeInsets.only(
              right: switch (showsBar) {
                true => Spacing.d12,
                false => 0,
              },
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
