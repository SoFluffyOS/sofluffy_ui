import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:sofluffy_ui/sofluffy_ui.dart';

/// The open menu of a [MenuButton] or a [ContextMenuRegion]: its entries
/// on a card, over a layer that closes it on a tap anywhere else or Escape.
/// ↑ and ↓ walk the entries and go round at either end, Home and End jump
/// to the first and the last, as menus do on every desktop.
class MenuOverlay extends StatefulWidget {
  const MenuOverlay({
    super.key,
    required this.entries,
    required this.onClose,
    required this.placement,
  });

  /// Puts the menu's card where it belongs in the overlay's `Stack`.
  final Widget Function(Widget menu) placement;
  final List<MenuEntry> entries;
  final VoidCallback onClose;

  @override
  State<MenuOverlay> createState() => _MenuOverlayState();
}

class _MenuOverlayState extends State<MenuOverlay> {
  static const _shadow = Color(0x33000000);

  /// The menu takes the keyboard as it opens, also from what had it: a
  /// menu opened with the Menu key or Shift+F10 is walked with the arrows
  /// and closed with Escape.
  final FocusNode _focus = FocusNode(debugLabel: 'menu');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _focus.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  static KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) {
      return KeyEventResult.ignored;
    }

    final rows = node.traversalDescendants.toList()
      ..sort((a, b) => a.rect.top.compareTo(b.rect.top));
    if (rows.isEmpty) {
      return KeyEventResult.ignored;
    }

    final current = rows.indexWhere((row) => row.hasPrimaryFocus);
    final last = rows.length - 1;
    final target = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowDown => (current + 1) % rows.length,
      LogicalKeyboardKey.arrowUp => switch (current <= 0) {
        true => last,
        false => current - 1,
      },
      LogicalKeyboardKey.home => 0,
      LogicalKeyboardKey.end => last,
      _ => null,
    };
    if (target == null) {
      return KeyEventResult.ignored;
    }

    rows[target].requestFocus();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final palette = MenuColors.of(context);

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): widget.onClose,
      },
      child: Focus(
        focusNode: _focus,
        autofocus: true,
        skipTraversal: true,
        onKeyEvent: _onKey,
        child: Stack(
          children: [
            Positioned.fill(
              // A screen reader closes the menu with its own dismiss
              // gesture, on the card below, not by finding this layer.
              child: GestureDetector(
                excludeFromSemantics: true,
                behavior: HitTestBehavior.opaque,
                onTap: widget.onClose,
                onSecondaryTap: widget.onClose,
              ),
            ),
            widget.placement(
              Semantics(
                container: true,
                explicitChildNodes: true,
                onDismiss: widget.onClose,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: palette.surface,
                    borderRadius: BorderRadius.circular(Spacing.d12),
                    boxShadow: [
                      BoxShadow(
                        color: _shadow,
                        blurRadius: Spacing.d24,
                        offset: Offset(0, Spacing.d8),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: Spacing.d6),
                    child: IntrinsicWidth(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final entry in widget.entries) ...[
                            if (entry.startsGroup) const _Divider(),
                            _MenuRow(
                              entry: entry,
                              keepsIconSpace: widget.entries.any(
                                (other) => other.icon != null,
                              ),
                              onClose: widget.onClose,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.entry,
    required this.keepsIconSpace,
    required this.onClose,
  });

  final MenuEntry entry;

  /// Lines up the labels when only some entries have an icon.
  final bool keepsIconSpace;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final palette = MenuColors.of(context);

    return Tappable(
      semanticButton: true,
      onTap: () {
        onClose();
        entry.onSelected();
      },
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: Spacing.d16,
          vertical: Spacing.d10,
        ),
        child: Row(
          children: [
            if (entry.icon case final icon?)
              Icon(icon, size: Spacing.d16, color: palette.mutedText),
            if (entry.icon == null && keepsIconSpace)
              SizedBox(width: Spacing.d16),
            if (keepsIconSpace) Spacing.h12,
            Text(
              entry.label,
              style: context.fluffyTheme.typography.base2.copyWith(
                color: palette.text,
              ),
            ),
            if (entry.shortcut case final shortcut?) ...[
              const Spacer(),
              Spacing.h24,
              ExcludeSemantics(
                child: Text(
                  shortcut,
                  style: context.fluffyTheme.typography.base2.copyWith(
                    color: palette.mutedText,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: Spacing.d6),
      child: ColoredBox(
        color: MenuColors.of(context).mutedText.withValues(alpha: 0.2),
        child: SizedBox(height: Spacing.d1),
      ),
    );
  }
}

/// The menu's colours, picked from the Fluffy theme for light and dark.
class MenuColors {
  const MenuColors._(this._theme);

  factory MenuColors.of(BuildContext context) =>
      MenuColors._(context.fluffyTheme);

  final FluffyThemeData _theme;

  Color get surface => switch (_theme.isDark) {
    true => _theme.colors.neutral6,
    false => _theme.colors.neutral2,
  };

  Color get text => switch (_theme.isDark) {
    true => _theme.colors.neutral1,
    false => _theme.colors.neutral7,
  };

  Color get mutedText => switch (_theme.isDark) {
    true => _theme.colors.neutral4,
    false => _theme.colors.neutral5,
  };
}
