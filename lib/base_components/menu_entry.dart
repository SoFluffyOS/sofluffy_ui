import 'package:flutter/widgets.dart';
import 'package:sofluffy_ui/sofluffy_ui.dart';

/// One line of a [MenuButton]'s menu.
class MenuEntry {
  const MenuEntry({
    required this.label,
    this.onSelected = _nothing,
    this.icon,
    this.startsGroup = false,
    this.shortcut,
    this.checked = false,
    this.children = const [],
  });

  final String label;
  final IconData? icon;
  final VoidCallback onSelected;

  /// Draws a thin line above this entry, to set a new group apart.
  final bool startsGroup;

  /// The keys that do the same, shown after the label, such as "Ctrl+N".
  final String? shortcut;

  /// Whether a ✓ marks it, as the size or the view chosen now.
  final bool checked;

  /// A submenu's entries: the entry opens them beside itself, and picks
  /// nothing itself.
  final List<MenuEntry> children;

  bool get opensSubmenu => children.isNotEmpty;

  static void _nothing() {}
}
