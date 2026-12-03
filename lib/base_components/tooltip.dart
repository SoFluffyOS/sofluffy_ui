import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:sofluffy_ui/sofluffy_ui.dart';

/// Shows [message] by [child] while a mouse rests on it, and names
/// [child] with it for screen readers. A press hides it, and so does
/// Escape, which it keeps from also reaching the focused widget.
///
/// Under a touch [FluffyDensity], a finger held still on [child] shows it
/// too, above [child], until [FluffyDurations.tooltipLinger] after the
/// finger lifts or the next touch anywhere. It waits a little longer than
/// a long press, so a long press that means something else, such as a
/// context menu or a selection, wins and the tooltip stays hidden.
class FluffyTooltip extends StatefulWidget {
  const FluffyTooltip({
    super.key,
    required this.message,
    required this.child,
    this.waitDuration = FluffyDurations.tooltip,
    this.preferBelow,
  });

  final String message;
  final Widget child;

  /// How long the mouse rests on [child] before the tooltip shows.
  final Duration waitDuration;

  /// Whether to show below [child] when it fits both above and below.
  /// Null shows it above, where the pointer can't cover it, and below
  /// only when there is no room above.
  final bool? preferBelow;

  @override
  State<FluffyTooltip> createState() => _FluffyTooltipState();
}

class _FluffyTooltipState extends State<FluffyTooltip> {
  OverlayEntry? _entry;
  Timer? _showTimer;

  /// Where the mouse last was over [FluffyTooltip.child], so a tooltip
  /// shown below starts under the cursor rather than beneath it.
  Offset? _pointer;

  /// Waits [_heldDelay] for a finger held still on [FluffyTooltip.child].
  /// Long presses that mean something accept at [kLongPressTimeout], or
  /// cancel the touch then, as context menus opened by a long press do,
  /// so they all decide before this one and it loses to each of them.
  late final _heldPress = LongPressGestureRecognizer(
    debugOwner: this,
    duration: _heldDelay,
    supportedDevices: _fingers,
  )..onLongPressStart = _showHeld;

  static final _heldDelay = kLongPressTimeout + kPressTimeout;

  static const _fingers = {
    PointerDeviceKind.touch,
    PointerDeviceKind.stylus,
    PointerDeviceKind.invertedStylus,
  };

  /// The finger holding the tooltip open, null when a mouse opened it or
  /// nothing shows.
  int? _heldPointer;
  int? _pressedPointer;
  Timer? _lingerTimer;

  void _show(PointerEnterEvent event) {
    _pointer = event.position;
    if (widget.message.isEmpty) return;
    _showTimer?.cancel();
    _showTimer = Timer(widget.waitDuration, _showTooltip);
  }

  void _press(PointerDownEvent event, {required bool isTouch}) {
    _hide();
    if (isTouch) {
      _pressedPointer = event.pointer;
      _heldPress.addPointer(event);
    }
  }

  void _showHeld(LongPressStartDetails _) {
    _pointer = null;
    _showTooltip();
    if (_entry == null) {
      return;
    }

    _heldPointer = _pressedPointer;
    GestureBinding.instance.pointerRouter.addGlobalRoute(_routeWhileHeld);
  }

  void _routeWhileHeld(PointerEvent event) {
    final isHeldFinger = event.pointer == _heldPointer;
    switch (event) {
      case PointerDownEvent():
        _hide();
      case PointerUpEvent() || PointerCancelEvent() when isHeldFinger:
        _lingerTimer = Timer(FluffyDurations.tooltipLinger, _hide);
    }
  }

  void _hide() {
    _showTimer?.cancel();
    _showTimer = null;
    _lingerTimer?.cancel();
    _lingerTimer = null;
    if (_heldPointer != null) {
      _heldPointer = null;
      GestureBinding.instance.pointerRouter.removeGlobalRoute(_routeWhileHeld);
    }
    final entry = _entry;
    if (entry == null) return;
    _entry = null;
    _stopListeningForEscape();
    try {
      entry.remove();
    } catch (_) {}
  }

  void _showTooltip() {
    if (!mounted || widget.message.isEmpty) return;
    if (_entry != null) return;

    final renderBox = context.findRenderObject();
    if (renderBox is! RenderBox || !renderBox.hasSize) return;

    final targetRect = renderBox.localToGlobal(Offset.zero) & renderBox.size;

    final overlay = Overlay.maybeOf(context);
    if (overlay == null) return;

    final entry = OverlayEntry(
      builder: (overlayContext) {
        final currentRenderBox = context.findRenderObject();
        final currentRect = switch (currentRenderBox) {
          final RenderBox box when box.hasSize =>
            box.localToGlobal(Offset.zero) & box.size,
          _ => targetRect,
        };
        final currentTheme = context.fluffyTheme;
        final currentWindowSize = MediaQuery.sizeOf(overlayContext);
        final currentAvailableHeight = math.max(
          Spacing.d0,
          currentWindowSize.height - Spacing.d16,
        );
        final currentMaxTextLines =
            switch (((currentAvailableHeight - Spacing.d8) / Spacing.d16)
                .floor()) {
              < 1 => 1,
              final count => count,
            };

        final currentBgColor = switch (currentTheme.isDark) {
          true => currentTheme.colors.neutral6,
          false => currentTheme.colors.neutral2,
        };
        final currentBorderColor = switch (currentTheme.isDark) {
          true => currentTheme.colors.neutral5,
          false => currentTheme.colors.neutral3,
        };
        final currentFgColor = switch (currentTheme.isDark) {
          true => currentTheme.colors.neutral1,
          false => currentTheme.colors.neutral7,
        };

        return Positioned.fill(
          child: IgnorePointer(
            child: CustomSingleChildLayout(
              delegate: _TooltipLayoutDelegate(
                targetRect: currentRect,
                margin: Spacing.d8,
                preferBelow: switch (_heldPointer) {
                  null => widget.preferBelow,
                  _ => false,
                },
                pointer: _pointer,
              ),
              child: DecoratedBox(
                decoration: ShapeDecoration(
                  color: currentBgColor,
                  shape: RoundedSuperellipseBorder(
                    borderRadius: Spacing.r8,
                    side: BorderSide(
                      color: currentBorderColor,
                      width: Spacing.d1,
                      strokeAlign: BorderSide.strokeAlignInside,
                    ),
                  ),
                  shadows: [
                    BoxShadow(
                      color: FluffyColors.shadowMedium,
                      blurRadius: Spacing.d12,
                      offset: Offset(Spacing.d0, Spacing.d4),
                    ),
                  ],
                ),
                child: ClipRSuperellipse(
                  borderRadius: Spacing.r8,
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: Spacing.d8,
                      vertical: Spacing.d4,
                    ),
                    child: SingleChildScrollView(
                      physics: const NeverScrollableScrollPhysics(),
                      child: Text(
                        widget.message,
                        maxLines: currentMaxTextLines,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          inherit: false,
                          color: currentFgColor,
                          fontSize: Spacing.d12,
                          fontWeight: FontWeight.normal,
                          fontFamily: 'system-ui',
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );

    _entry = entry;
    overlay.insert(entry);
    _listenForEscape();
  }

  // The early handler runs before the focused widget sees the key, so
  // Escape hides the tooltip without also closing a dialog or clearing a
  // field. With nothing focused, only the keyboard handler hears it.
  void _listenForEscape() {
    FocusManager.instance.addEarlyKeyEventHandler(_handleEarlyKeyEvent);
    HardwareKeyboard.instance.addHandler(_handleUnfocusedKeyEvent);
  }

  void _stopListeningForEscape() {
    FocusManager.instance.removeEarlyKeyEventHandler(_handleEarlyKeyEvent);
    HardwareKeyboard.instance.removeHandler(_handleUnfocusedKeyEvent);
  }

  bool _isEscapeDown(KeyEvent event) {
    final isDown = event is KeyDownEvent || event is KeyRepeatEvent;
    return isDown && event.logicalKey == LogicalKeyboardKey.escape;
  }

  KeyEventResult _handleEarlyKeyEvent(KeyEvent event) {
    if (!_isEscapeDown(event) || _entry == null) {
      return KeyEventResult.ignored;
    }

    _hide();
    return KeyEventResult.handled;
  }

  bool _handleUnfocusedKeyEvent(KeyEvent event) {
    final hasFocus = FocusManager.instance.primaryFocus != null;
    if (hasFocus || !_isEscapeDown(event) || _entry == null) {
      return false;
    }

    _hide();
    return true;
  }

  @override
  void didUpdateWidget(FluffyTooltip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.message.isEmpty && _entry != null) {
      _hide();
      return;
    }
    if (widget.message != oldWidget.message && _entry != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _entry != null) {
          _entry?.markNeedsBuild();
        }
      });
    }
  }

  @override
  void dispose() {
    _hide();
    _heldPress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.message.isEmpty) return widget.child;

    final isTouch = context.fluffyDensity.isTouch;

    return Semantics(
      tooltip: widget.message,
      child: Listener(
        onPointerDown: (event) => _press(event, isTouch: isTouch),
        child: MouseRegion(
          onEnter: _show,
          onHover: (event) => _pointer = event.position,
          onExit: (_) => _hide(),
          child: widget.child,
        ),
      ),
    );
  }
}

class _TooltipLayoutDelegate extends SingleChildLayoutDelegate {
  const _TooltipLayoutDelegate({
    required this.targetRect,
    required this.margin,
    required this.preferBelow,
    required this.pointer,
  });

  final Rect targetRect;
  final double margin;
  final bool? preferBelow;
  final Offset? pointer;

  /// How far the arrow cursor reaches below its tip, with a little room.
  static double get cursorExtent => Spacing.d24;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    final maxAvailableWidth = math.max(
      Spacing.d0,
      constraints.maxWidth - margin * 2,
    );
    final maxWidth = math.min(Spacing.d320, maxAvailableWidth);
    final maxHeight = math.max(
      Spacing.d0,
      constraints.maxHeight - margin * 2,
    );
    return BoxConstraints(
      maxWidth: maxWidth,
      maxHeight: maxHeight,
    );
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final maxX = math.max(margin, size.width - margin - childSize.width);
    final idealX = targetRect.center.dx - childSize.width / 2;
    final x = idealX.clamp(margin, maxX);

    final fitsAbove = targetRect.top - margin - childSize.height >= margin;
    final fitsBelow =
        targetRect.bottom + margin + childSize.height <= size.height - margin;
    final preferBelow = this.preferBelow ?? false;

    final showBelow = switch ((fitsAbove, fitsBelow)) {
      (true, true) => preferBelow,
      (false, true) => true,
      (true, false) => false,
      (false, false) => preferBelow,
    };

    final maxY = math.max(margin, size.height - margin - childSize.height);
    final belowCursor = switch (pointer) {
      final pointer? => pointer.dy + cursorExtent,
      null => Spacing.d0,
    };
    final idealY = switch (showBelow) {
      true => math.max(targetRect.bottom + margin, belowCursor),
      false => targetRect.top - margin - childSize.height,
    };
    final y = idealY.clamp(margin, maxY);

    return Offset(x, y);
  }

  @override
  bool shouldRelayout(_TooltipLayoutDelegate oldDelegate) {
    return targetRect != oldDelegate.targetRect ||
        margin != oldDelegate.margin ||
        preferBelow != oldDelegate.preferBelow ||
        pointer != oldDelegate.pointer;
  }
}
