import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:sofluffy_ui/sofluffy_ui.dart';

/// The open menu of a [MenuButton] or a [ContextMenuRegion]: its entries
/// on a card, over a layer that closes it on a tap anywhere else or Escape.
/// ↑ and ↓ walk the entries and go round at either end, Home and End jump
/// to the first and the last, as menus do on every desktop.
///
/// An entry with [MenuEntry.children] opens a submenu beside itself: when
/// the pointer rests on it, on a tap, or with → or Enter; ← or Escape goes
/// back. As on a Mac, the pointer and the keys share one highlight.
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

/// An open submenu: the entry it belongs to, where that entry's row is in
/// the overlay, and whether its first row takes the keys as it opens.
typedef _Open = ({MenuEntry entry, Rect row, bool keys});

class _MenuOverlayState extends State<MenuOverlay> {
  /// The main card takes the keyboard as it opens, also from what had it:
  /// a menu opened with the Menu key or Shift+F10 is walked with the
  /// arrows and closed with Escape.
  final _main = FocusNode(debugLabel: 'menu', skipTraversal: true);
  final _stack = GlobalKey();
  _Open? _open;

  /// The row of the main card whose submenu is open, to give the keys back
  /// to as it closes.
  FocusNode? _opener;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _main.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _main.dispose();
    super.dispose();
  }

  void _pick(MenuEntry entry) {
    widget.onClose();
    entry.onSelected();
  }

  /// Opens [entry]'s submenu beside its row, [from] the main card's row
  /// that holds it.
  void _openSubmenu(MenuEntry entry, FocusNode from, {required bool keys}) {
    final row = from.context?.findRenderObject();
    final stack = _stack.currentContext?.findRenderObject();
    if (row is! RenderBox || stack is! RenderBox || !row.hasSize) {
      return;
    }

    final topLeft = stack.globalToLocal(row.localToGlobal(Offset.zero));
    final open = _open;
    _opener = from;
    if (open != null && open.entry == entry && !keys) {
      return;
    }

    setState(() => _open = (entry: entry, row: topLeft & row.size, keys: keys));
  }

  void _closeSubmenu({bool focusOpener = false}) {
    if (_open == null) {
      return;
    }

    setState(() => _open = null);
    if (focusOpener) {
      _opener?.requestFocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    final open = _open;

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): widget.onClose,
      },
      child: Stack(
        key: _stack,
        children: [
          Positioned.fill(
            // A screen reader closes the menu with its own dismiss
            // gesture, on the card below, not by finding this layer.
            child: Listener(
              behavior: HitTestBehavior.opaque,
              // The press itself: a mouse often moves before it lets go,
              // which makes it no tap.
              onPointerDown: (_) => widget.onClose(),
            ),
          ),
          widget.placement(
            _MenuCard(
              focus: _main,
              entries: widget.entries,
              open: open?.entry,
              onPick: _pick,
              onDismiss: widget.onClose,
              onSubmenu: _openSubmenu,
              onPlainRow: () => _closeSubmenu(),
            ),
          ),
          if (open != null)
            Positioned.fill(
              child: CustomSingleChildLayout(
                delegate: _SubmenuLayout(open.row),
                child: _MenuCard(
                  key: ValueKey(open.entry),
                  entries: open.entry.children,
                  autofocus: open.keys,
                  onPick: _pick,
                  onDismiss: () => _closeSubmenu(focusOpener: true),
                  onBack: () => _closeSubmenu(focusOpener: true),
                  onSubmenu: (_, _, {required keys}) {},
                  onPlainRow: () {},
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Puts a submenu beside the row that opened it, its first row level with
/// that one, on the right where it fits and on the left where it doesn't.
class _SubmenuLayout extends SingleChildLayoutDelegate {
  const _SubmenuLayout(this.row);
  final Rect row;
  static const _margin = 8.0;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      constraints.deflate(const EdgeInsets.all(_margin)).loosen();

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    const inset = _MenuCard.inset;
    final right = row.right + inset;
    final x = switch (right + childSize.width <= size.width - _margin) {
      true => right,
      false => math.max(_margin, row.left - inset - childSize.width),
    };
    final y = math.max(
      _margin,
      math.min(row.top - inset, size.height - childSize.height - _margin),
    );
    return Offset(x, y);
  }

  @override
  bool shouldRelayout(_SubmenuLayout oldDelegate) => row != oldDelegate.row;
}

/// One card of entries, the main menu's or a submenu's. Its rows sit
/// [inset] in from its edges, their corners nested in its own.
class _MenuCard extends StatefulWidget {
  const _MenuCard({
    super.key,
    required this.entries,
    required this.onPick,
    required this.onDismiss,
    required this.onSubmenu,
    required this.onPlainRow,
    this.focus,
    this.open,
    this.autofocus = false,
    this.onBack,
  });

  final List<MenuEntry> entries;
  final FocusNode? focus;

  /// The entry whose submenu is open, marked while the pointer is in it.
  final MenuEntry? open;
  final bool autofocus;
  final ValueChanged<MenuEntry> onPick;
  final VoidCallback onDismiss;
  final void Function(MenuEntry entry, FocusNode row, {required bool keys})
  onSubmenu;

  /// A row without a submenu took the highlight: any open submenu closes.
  final VoidCallback onPlainRow;

  /// ← in a submenu: back to the row that opened it.
  final VoidCallback? onBack;

  /// The card's corners, and the room between its edges and its rows.
  static const radius = 12.0;
  static const inset = 5.0;

  @override
  State<_MenuCard> createState() => _MenuCardState();
}

class _MenuCardState extends State<_MenuCard> {
  static const _shadow = Color(0x33000000);
  FocusNode? _own;
  FocusNode get _focus =>
      widget.focus ?? (_own ??= FocusNode(skipTraversal: true));
  late final _rows = [
    for (final entry in widget.entries)
      FocusNode(debugLabel: 'menu entry ${entry.label}'),
  ];

  /// The submenu waiting for the pointer to rest on its row.
  Timer? _rest;

  @override
  void initState() {
    super.initState();
    if (widget.autofocus) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _rows.isNotEmpty) {
          _rows.first.requestFocus();
        }
      });
    }
  }

  @override
  void dispose() {
    _rest?.cancel();
    for (final row in _rows) {
      row.dispose();
    }
    _own?.dispose();
    super.dispose();
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) {
      return KeyEventResult.ignored;
    }

    final current = _rows.indexWhere((row) => row.hasPrimaryFocus);
    final last = _rows.length - 1;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowLeft ||
        (key == LogicalKeyboardKey.escape && widget.onBack != null)) {
      if (widget.onBack case final back?) {
        back();
        return KeyEventResult.handled;
      }

      return KeyEventResult.ignored;
    }

    if (key == LogicalKeyboardKey.arrowRight && current >= 0) {
      final entry = widget.entries[current];
      if (entry.opensSubmenu) {
        widget.onSubmenu(entry, _rows[current], keys: true);
        return KeyEventResult.handled;
      }

      return KeyEventResult.ignored;
    }

    final target = switch (key) {
      LogicalKeyboardKey.arrowDown => (current + 1) % _rows.length,
      LogicalKeyboardKey.arrowUp => switch (current <= 0) {
        true => last,
        false => current - 1,
      },
      LogicalKeyboardKey.home => 0,
      LogicalKeyboardKey.end => last,
      _ => null,
    };
    if (target == null || _rows.isEmpty) {
      return KeyEventResult.ignored;
    }

    _rows[target].requestFocus();
    return KeyEventResult.handled;
  }

  void _highlighted(int index, {required bool pointer}) {
    _rest?.cancel();
    final entry = widget.entries[index];
    if (!entry.opensSubmenu) {
      widget.onPlainRow();
      return;
    }

    if (!pointer) {
      return;
    }

    // As on a Mac, the submenu opens once the pointer rests on its row.
    _rest = Timer(const Duration(milliseconds: 160), () {
      if (mounted) {
        widget.onSubmenu(entry, _rows[index], keys: false);
      }
    });
  }

  void _activate(int index, {required bool keys}) {
    final entry = widget.entries[index];
    if (entry.opensSubmenu) {
      _rest?.cancel();
      widget.onSubmenu(entry, _rows[index], keys: keys);
      return;
    }

    widget.onPick(entry);
  }

  @override
  Widget build(BuildContext context) {
    final palette = MenuColors.of(context);
    final keepsIconSpace = widget.entries.any(
      (entry) => entry.icon != null || entry.checked,
    );

    return Focus(
      focusNode: _focus,
      onKeyEvent: _onKey,
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        onDismiss: widget.onDismiss,
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: palette.surface,
            shape: RoundedSuperellipseBorder(
              borderRadius: BorderRadius.circular(_MenuCard.radius),
              side: BorderSide(color: palette.edge, width: .5),
            ),
            shadows: [
              BoxShadow(
                color: _shadow,
                blurRadius: Spacing.d24,
                offset: Offset(0, Spacing.d8),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(_MenuCard.inset),
            child: IntrinsicWidth(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (index, entry) in widget.entries.indexed) ...[
                    if (entry.startsGroup) const _Divider(),
                    _MenuRow(
                      entry: entry,
                      focus: _rows[index],
                      keepsIconSpace: keepsIconSpace,
                      opened: identical(entry, widget.open),
                      onHighlight: (pointer) =>
                          _highlighted(index, pointer: pointer),
                      onActivate: (keys) => _activate(index, keys: keys),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MenuRow extends StatefulWidget {
  const _MenuRow({
    required this.entry,
    required this.focus,
    required this.keepsIconSpace,
    required this.opened,
    required this.onHighlight,
    required this.onActivate,
  });

  final MenuEntry entry;
  final FocusNode focus;

  /// Lines up the labels when only some entries have an icon.
  final bool keepsIconSpace;

  /// Whether its submenu is open: it stays marked while the pointer is in
  /// the submenu.
  final bool opened;

  /// Called as the row takes the highlight, from the pointer or the keys.
  final ValueChanged<bool> onHighlight;

  /// Called on a click or tap, or with Enter or Space from the keys.
  final ValueChanged<bool> onActivate;

  /// A row's corners, nested in the card's.
  static const radius = _MenuCard.radius - _MenuCard.inset;

  @override
  State<_MenuRow> createState() => _MenuRowState();
}

class _MenuRowState extends State<_MenuRow> {
  bool _pointer = false;

  @override
  void initState() {
    super.initState();
    widget.focus.addListener(_focusChanged);
  }

  @override
  void didUpdateWidget(_MenuRow old) {
    super.didUpdateWidget(old);
    if (old.focus != widget.focus) {
      old.focus.removeListener(_focusChanged);
      widget.focus.addListener(_focusChanged);
    }
  }

  @override
  void dispose() {
    widget.focus.removeListener(_focusChanged);
    super.dispose();
  }

  void _focusChanged() {
    setState(() {});
    if (widget.focus.hasPrimaryFocus) {
      widget.onHighlight(_pointer);
    }
    _pointer = false;
  }

  @override
  Widget build(BuildContext context) {
    final palette = MenuColors.of(context);
    final entry = widget.entry;
    final lit = widget.focus.hasPrimaryFocus || widget.opened;
    final text = switch (lit) {
      true => palette.onAccent,
      false => palette.text,
    };
    final muted = switch (lit) {
      true => palette.onAccent.withValues(alpha: .78),
      false => palette.mutedText,
    };
    final style = context.fluffyTheme.typography.base2;

    return Semantics(
      button: true,
      selected: entry.checked,
      label: entry.label,
      onTap: () => widget.onActivate(false),
      child: ExcludeSemantics(
        child: Focus(
          focusNode: widget.focus,
          onKeyEvent: (node, event) {
            final key = event.logicalKey;
            if (event is KeyDownEvent &&
                (key == LogicalKeyboardKey.enter ||
                    key == LogicalKeyboardKey.numpadEnter ||
                    key == LogicalKeyboardKey.space)) {
              widget.onActivate(true);
              return KeyEventResult.handled;
            }

            return KeyEventResult.ignored;
          },
          child: MouseRegion(
            cursor: SystemMouseCursors.basic,
            onEnter: (_) {
              if (widget.focus.hasPrimaryFocus) {
                widget.onHighlight(true);
                return;
              }

              // Focus moves a moment later: it came from the pointer.
              _pointer = true;
              widget.focus.requestFocus();
            },
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => widget.onActivate(false),
              child: DecoratedBox(
                decoration: ShapeDecoration(
                  color: switch (lit) {
                    true => palette.accent,
                    false => null,
                  },
                  shape: RoundedSuperellipseBorder(
                    borderRadius: BorderRadius.circular(_MenuRow.radius),
                  ),
                ),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: Spacing.d10,
                    vertical: Spacing.d6,
                  ),
                  child: Row(
                    children: [
                      if (entry.checked)
                        _Glyph(_GlyphShape.check, color: text)
                      else if (entry.icon case final icon?)
                        Icon(icon, size: Spacing.d16, color: muted)
                      else if (widget.keepsIconSpace)
                        SizedBox(width: Spacing.d16),
                      if (widget.keepsIconSpace) const SizedBox(width: 10),
                      Text(entry.label, style: style.copyWith(color: text)),
                      if (entry.shortcut case final shortcut?) ...[
                        const Spacer(),
                        Spacing.h24,
                        ExcludeSemantics(
                          child: Text(
                            shortcut,
                            style: style.copyWith(color: muted),
                          ),
                        ),
                      ],
                      if (entry.opensSubmenu) ...[
                        const Spacer(),
                        Spacing.h24,
                        _Glyph(_GlyphShape.chevron, color: muted),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

enum _GlyphShape { check, chevron }

/// A ✓ or a ›, drawn as thin strokes, as a Mac's menus draw them.
class _Glyph extends StatelessWidget {
  const _Glyph(this.shape, {required this.color});
  final _GlyphShape shape;
  final Color color;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(Spacing.d16),
    painter: _GlyphPainter(shape, color),
  );
}

class _GlyphPainter extends CustomPainter {
  const _GlyphPainter(this.shape, this.color);
  final _GlyphShape shape;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final w = size.width;
    final h = size.height;
    final path = switch (shape) {
      _GlyphShape.check =>
        Path()
          ..moveTo(w * .2, h * .52)
          ..lineTo(w * .42, h * .74)
          ..lineTo(w * .8, h * .28),
      _GlyphShape.chevron =>
        Path()
          ..moveTo(w * .4, h * .25)
          ..lineTo(w * .65, h * .5)
          ..lineTo(w * .4, h * .75),
    };
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_GlyphPainter oldDelegate) =>
      oldDelegate.shape != shape || oldDelegate.color != color;
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) {
    // Inset as far as the labels, as a Mac's separators are.
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: Spacing.d10,
        vertical: Spacing.d4,
      ),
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

  /// The highlighted row's fill, and what is drawn on it.
  Color get accent => _theme.colors.primary;
  Color get onAccent => const Color(0xffffffff);

  /// The card's thin outline, which sets it apart from a like surface.
  Color get edge => text.withValues(
    alpha: switch (_theme.isDark) {
      true => .12,
      false => .08,
    },
  );
}
