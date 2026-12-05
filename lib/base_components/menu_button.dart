import 'package:flutter/widgets.dart';
import 'package:sofluffy_ui/base_components/menu_overlay.dart';
import 'package:sofluffy_ui/sofluffy_ui.dart';

/// An icon that opens a short menu right under itself. The menu closes on
/// a pick, a tap anywhere else, or Escape. Used where a dialog would be too
/// much, such as a "more" menu in a toolbar.
class MenuButton extends StatefulWidget {
  const MenuButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.entries,
    this.label,
    this.opensRight = false,
  });

  final IconData icon;
  final String tooltip;

  /// Draws the button outlined with this next to the icon, for a menu that
  /// sits in a row of buttons, such as "More".
  final String? label;
  final List<MenuEntry> entries;

  /// Starts the menu at the icon's left edge instead of its right, for an
  /// icon near the left of the screen, such as at the end of a sidebar.
  final bool opensRight;

  @override
  State<MenuButton> createState() => _MenuButtonState();
}

class _MenuButtonState extends State<MenuButton> {
  final OverlayPortalController _menu = OverlayPortalController();
  final LayerLink _anchor = LayerLink();

  @override
  Widget build(BuildContext context) {
    return CompositedTransformTarget(
      link: _anchor,
      child: OverlayPortal(
        controller: _menu,
        overlayChildBuilder: (overlay) {
          final opensUp = _isLow(overlay);
          final (target, follower) = _side(opensUp);

          return MenuOverlay(
            entries: widget.entries,
            onClose: _menu.hide,
            placement: (menu) => Positioned(
              left: 0,
              top: 0,
              child: CompositedTransformFollower(
                link: _anchor,
                showWhenUnlinked: false,
                targetAnchor: target,
                followerAnchor: follower,
                offset: Offset(0, switch (opensUp) {
                  true => -Spacing.d4,
                  false => Spacing.d4,
                }),
                child: menu,
              ),
            ),
          );
        },
        child: _button(context),
      ),
    );
  }

  /// An icon sits at the end of a toolbar, so its menu grows back from the
  /// icon's right edge. A labelled button sits among others, so its menu
  /// starts at the button's left edge.
  /// A button in the lower half of the screen opens its menu upwards
  /// instead, or the last entries would fall off the bottom.
  (Alignment, Alignment) _side(bool opensUp) =>
      switch ((widget.label, widget.opensRight, opensUp)) {
        (null, false, false) => (Alignment.bottomRight, Alignment.topRight),
        (null, false, true) => (Alignment.topRight, Alignment.bottomRight),
        (_, _, false) => (Alignment.bottomLeft, Alignment.topLeft),
        (_, _, true) => (Alignment.topLeft, Alignment.bottomLeft),
      };

  bool _isLow(BuildContext overlay) {
    final button = context.findRenderObject();
    final screen = Overlay.of(overlay).context.findRenderObject();
    if (button is! RenderBox ||
        screen is! RenderBox ||
        !button.hasSize ||
        !screen.hasSize) {
      return false;
    }

    final middle = button.localToGlobal(
      button.size.center(Offset.zero),
      ancestor: screen,
    );
    return middle.dy > screen.size.height / 2;
  }

  Widget _button(BuildContext context) {
    final label = widget.label;
    if (label != null) {
      return Button(
        variant: ButtonVariant.ghost,
        mainAxisSize: MainAxisSize.min,
        label: label,
        tooltip: widget.tooltip,
        icon: Icon(widget.icon, size: Spacing.d16),
        onPressed: _menu.toggle,
      );
    }

    return Tappable(
      tooltip: widget.tooltip,
      onTap: _menu.toggle,
      child: Padding(
        padding: EdgeInsets.all(Spacing.d6),
        child: Icon(
          widget.icon,
          size: Spacing.d20,
          color: MenuColors.of(context).text,
        ),
      ),
    );
  }
}
