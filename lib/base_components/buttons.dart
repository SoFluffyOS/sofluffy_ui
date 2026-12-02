import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:sofluffy_ui/sofluffy_ui.dart';

part 'round_button.dart';

enum ButtonState { normal, hover, focus, pressing, disabled }

enum ButtonTitleExpand { none, shrink, expand }

Color _highestContrastColor(Color background, Color first, Color second) {
  final backgroundLuminance = background.computeLuminance();
  final firstLuminance = first.computeLuminance();
  final secondLuminance = second.computeLuminance();
  final firstContrast = _contrastRatio(backgroundLuminance, firstLuminance);
  final secondContrast = _contrastRatio(backgroundLuminance, secondLuminance);
  return firstContrast >= secondContrast ? first : second;
}

double _contrastRatio(double firstLuminance, double secondLuminance) {
  final lighter = firstLuminance > secondLuminance
      ? firstLuminance
      : secondLuminance;
  final darker = firstLuminance > secondLuminance
      ? secondLuminance
      : firstLuminance;
  return (lighter + 0.05) / (darker + 0.05);
}

enum ButtonVariant {
  primary,
  secondary,
  ghost,

  /// A primary button for an action that deletes or discards, filled red
  /// instead of the accent: Delete, Discard, Drop.
  destructive;

  Color? getForegroundColor(
    BuildContext context,
    ButtonState state,
    Color? fillColor,
  ) {
    final isDark = context.isDark;
    final theme = context.fluffyTheme;
    switch (this) {
      case ButtonVariant.destructive:
        return ButtonVariant.primary.getForegroundColor(
          context,
          state,
          fillColor ?? FluffyColors.destructive,
        );
      case ButtonVariant.primary:
        if (state == ButtonState.disabled) {
          return isDark ? theme.colors.neutral4 : theme.colors.neutral5;
        }
        final baseColor = fillColor ?? theme.colors.primary;
        return _highestContrastColor(
          baseColor,
          theme.colors.neutral7,
          theme.colors.neutral1,
        );
      case ButtonVariant.secondary:
        if (fillColor != null) {
          return ButtonVariant.primary.getForegroundColor(
            context,
            state,
            fillColor,
          );
        }
        return isDark ? theme.colors.neutral7 : theme.colors.neutral1;
      case ButtonVariant.ghost:
        if (fillColor != null) {
          return fillColor;
        }
        return isDark ? theme.colors.neutral1 : theme.colors.neutral7;
    }
  }

  /// A ghost button's outline. In light mode, a step darker than the
  /// dividers' [ColorData.neutral3], toward [ColorData.neutral4]: on a
  /// light card, which the dividers' colour barely differs from, it reads
  /// at a glance.
  static Color outlineColor(BuildContext context) {
    final colors = context.fluffyTheme.colors;
    return switch (context.isDark) {
      true => colors.neutral5,
      false =>
        Color.lerp(colors.neutral3, colors.neutral4, _lightOutlineDepth) ??
            colors.neutral3,
    };
  }

  /// How far from the dividers' colour toward the muted one a light
  /// outline sits.
  static const _lightOutlineDepth = 0.4;

  Color? getBorderColor(
    BuildContext context,
    ButtonState state,
    Color? fillColor,
  ) {
    switch (this) {
      case ButtonVariant.destructive:
        return ButtonVariant.primary.getBorderColor(
          context,
          state,
          fillColor ?? FluffyColors.destructive,
        );

      /// ButtonVariant.primary.
      case ButtonVariant.primary:
        final baseColor = getBackgroundColor(context, state, fillColor);
        if (state == ButtonState.disabled) {
          return FluffyColors.transparent;
        }
        if (state == ButtonState.pressing) {
          return Color.lerp(baseColor, FluffyColors.black, 0.1);
        }
        return baseColor;

      /// ButtonVariant.ghost.
      case ButtonVariant.ghost:
        if (fillColor != null && state == ButtonState.pressing) {
          return FluffyColors.transparent;
        }
        final baseColor =
            fillColor?.withValues(alpha: 0.25) ?? outlineColor(context);
        if (state == ButtonState.disabled) {
          return baseColor.withValues(alpha: 0.5);
        }
        return baseColor;

      /// ButtonVariant.secondary.
      case ButtonVariant.secondary:
        if (fillColor != null) {
          return ButtonVariant.primary.getBorderColor(
            context,
            state,
            fillColor,
          );
        }
        return FluffyColors.transparent;
    }
  }

  Color? getBackgroundColor(
    BuildContext context,
    ButtonState state,
    Color? fillColor,
  ) {
    final isDark = context.isDark;
    final theme = context.fluffyTheme;
    switch (this) {
      case ButtonVariant.destructive:
        return ButtonVariant.primary.getBackgroundColor(
          context,
          state,
          fillColor ?? FluffyColors.destructive,
        );

      /// ButtonVariant.primary.
      case ButtonVariant.primary:
        if (state == ButtonState.disabled) {
          return isDark
              ? theme.colors.neutral5.withValues(alpha: 0.3)
              : theme.colors.neutral3;
        }
        final baseColor = fillColor ?? theme.colors.primary;
        if (state == ButtonState.hover) {
          return baseColor.withValues(alpha: 0.8);
        }
        return baseColor;

      /// ButtonVariant.ghost: clear at rest and disabled, so it takes the
      /// colour of whatever it sits on; filled while hovered or pressed.
      /// Clear is the hover fill at no opacity, so the fill fades in
      /// without passing through black.
      case ButtonVariant.ghost:
        final hoverColor = switch (fillColor) {
          final fillColor? =>
            Color.lerp(
                  isDark ? theme.colors.neutral7 : theme.colors.neutral1,
                  fillColor,
                  0.25,
                ) ??
                fillColor,
          null => isDark ? theme.colors.neutral5 : theme.colors.neutral3,
        };
        if (state == ButtonState.hover || state == ButtonState.pressing) {
          return hoverColor;
        }
        return hoverColor.withValues(alpha: 0);

      /// ButtonVariant.secondary.
      case ButtonVariant.secondary:
        final baseColor =
            fillColor ??
            (isDark ? theme.colors.neutral1 : theme.colors.neutral7);
        if (state == ButtonState.disabled) {
          return baseColor.withValues(alpha: 0.5);
        }
        return baseColor;
    }
  }
}

class Button extends StatefulWidget {
  final ButtonVariant variant;

  final Function? onPressed;

  final String? label;

  final Widget? icon;
  final Widget? child;
  final Widget? trailingIcon;

  final Color? color;

  final bool enable;
  final bool enableHover;

  final ButtonTitleExpand titleExpand;

  final String? tooltip;
  final String? semanticLabel;

  final double? width;
  final double? height;
  final double? borderWidth;
  final double? radius;

  final EdgeInsets? padding;

  final MainAxisSize? mainAxisSize;
  final MainAxisAlignment? mainAxisAlignment;

  final TextAlign? labelTextAlign;

  const Button({
    super.key,
    required this.variant,
    this.label,
    this.icon,
    this.trailingIcon,
    this.color,
    this.tooltip,
    this.enable = true,
    this.enableHover = true,
    this.titleExpand = ButtonTitleExpand.none,
    this.onPressed,
    this.child,
    this.semanticLabel,
    this.width,
    this.height,
    this.borderWidth,
    this.radius,
    this.padding,
    this.mainAxisSize,
    this.mainAxisAlignment,
    this.labelTextAlign,
  }) : assert(
         (label != null && child == null) || (label == null && child != null),
         'Either label or child must be provided',
       );

  @override
  State<Button> createState() => _ButtonState();
}

class _ButtonState extends State<Button> {
  late final ValueNotifier<ButtonState> stateNotifier = ValueNotifier(
    _isEnabled ? ButtonState.normal : ButtonState.disabled,
  );

  /// Whether it can be pressed: [Button.enable], with something to call,
  /// as a Flutter button without `onPressed` is disabled.
  bool get _isEnabled => widget.enable && widget.onPressed != null;

  @override
  void didUpdateWidget(covariant Button oldWidget) {
    super.didUpdateWidget(oldWidget);
    final wasEnabled = oldWidget.enable && oldWidget.onPressed != null;
    if (_isEnabled != wasEnabled) {
      stateNotifier.value = _isEnabled
          ? ButtonState.normal
          : ButtonState.disabled;
    }
  }

  /// A ring that stands out from the button's own fill: the accent around
  /// an outlined or dark button, the text colour around an accent one.
  Color _focusRingColor(BuildContext context) {
    final theme = context.fluffyTheme;
    final isFilled = switch (widget.variant) {
      ButtonVariant.primary || ButtonVariant.destructive => true,
      ButtonVariant.secondary || ButtonVariant.ghost => false,
    };
    if (!isFilled) return theme.colors.primary;
    return context.isDark ? theme.colors.neutral1 : theme.colors.neutral7;
  }

  @override
  Widget build(BuildContext context) {
    final isCompact = !context.fluffyDensity.drawsLarge;
    final fillsRow = switch (context.fluffyTargetPlatform) {
      TargetPlatform.macOS ||
      TargetPlatform.windows ||
      TargetPlatform.linux => false,
      _ => true,
    };

    // A tooltip that repeats the label would be read twice.
    final spokenLabel = widget.semanticLabel ?? widget.tooltip;
    late final Widget child;
    if (widget.child case final thisChild?) {
      child = thisChild;
    } else if (widget.label case final label?) {
      final typography = context.fluffyTheme.typography;
      child = Text(
        label,
        // A label of its own replaces the visible one for screen readers.
        semanticsLabel: widget.semanticLabel != null || label == spokenLabel
            ? ''
            : null,
        style: (isCompact ? typography.caption1 : typography.base1).copyWith(
          color: widget.variant.getForegroundColor(
            context,
            stateNotifier.value,
            widget.color,
          ),
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: widget.labelTextAlign ?? TextAlign.center,
      );
    } else {
      child = const SizedBox.shrink();
    }
    return Semantics(
      button: true,
      enabled: _isEnabled,
      // Its target's room stays while it's disabled, so a button that turns
      // on, such as Commit once there's a message, keeps its size.
      child: TouchTarget(
        child: ValueListenableBuilder(
          valueListenable: stateNotifier,
          builder: (context, state, _) {
            return Tappable(
              semanticLabel: widget.semanticLabel,
              semanticButton: false,
              onStateChanged: (newState) {
                if (!_isEnabled) {
                  stateNotifier.value = ButtonState.disabled;
                  return;
                }
                switch (newState) {
                  case TappableState.normal:
                    stateNotifier.value = ButtonState.normal;
                    break;
                  case TappableState.hover:
                    stateNotifier.value = ButtonState.hover;
                    break;
                  case TappableState.focus:
                    stateNotifier.value = ButtonState.focus;
                    break;
                  case TappableState.pressed:
                    stateNotifier.value = ButtonState.pressing;
                    break;
                }
              },
              enableAnimation: true,
              enableHoverOverlay: false,
              enableFocusBorder: false,
              tooltip: widget.tooltip,
              onTap: _isEnabled
                  ? () {
                      HapticFeedback.lightImpact();
                      widget.onPressed?.call();
                    }
                  : null,
              enableHover: widget.enableHover,
              hoverOverlayBorderRadius: widget.radius ?? Spacing.d12,
              hoverOverlayColorTint:
                  widget.color ??
                  widget.variant.getBackgroundColor(
                    context,
                    state,
                    widget.color,
                  ),
              child: Builder(
                builder: (context) {
                  final fgColor = widget.variant.getForegroundColor(
                    context,
                    state,
                    widget.color,
                  );
                  return AnimatedContainer(
                    foregroundDecoration: state == ButtonState.focus
                        ? ShapeDecoration(
                            shape: RoundedSuperellipseBorder(
                              borderRadius: BorderRadius.all(
                                Radius.circular(widget.radius ?? 12.0),
                              ),
                              side: BorderSide(
                                color: _focusRingColor(context),
                                width: Spacing.d2,
                                strokeAlign: BorderSide.strokeAlignOutside,
                              ),
                            ),
                          )
                        : null,
                    width: widget.width,
                    height: widget.height,
                    constraints: BoxConstraints(
                      minHeight: isCompact ? Spacing.d32 : Spacing.d36,
                    ),
                    duration: const Duration(milliseconds: 400),
                    curve: Curves.easeOut,
                    padding:
                        widget.padding ??
                        (isCompact
                            ? EdgeInsets.symmetric(
                                horizontal: Spacing.d12,
                                vertical: Spacing.d8,
                              )
                            : EdgeInsets.symmetric(
                                horizontal: Spacing.d24,
                                vertical: Spacing.d12,
                              )),
                    decoration: ShapeDecoration(
                      color: widget.variant.getBackgroundColor(
                        context,
                        state,
                        widget.color,
                      ),
                      shape: RoundedSuperellipseBorder(
                        borderRadius: BorderRadius.all(
                          Radius.circular(widget.radius ?? 12.0),
                        ),
                        side: BorderSide(
                          style: widget.borderWidth == 0
                              ? BorderStyle.none
                              : BorderStyle.solid,
                          color:
                              widget.variant.getBorderColor(
                                context,
                                state,
                                widget.color,
                              ) ??
                              FluffyColors.transparent,
                          width: widget.borderWidth ?? Spacing.d2,
                          strokeAlign: BorderSide.strokeAlignInside,
                        ),
                      ),
                    ),
                    child: IconTheme.merge(
                      data: IconThemeData(color: fgColor),
                      child: DefaultTextStyle.merge(
                        style: TextStyle(color: fgColor),
                        child: ButtonLabelRow(
                          mainAxisSize:
                              widget.mainAxisSize ??
                              switch (fillsRow) {
                                true => MainAxisSize.max,
                                false => MainAxisSize.min,
                              },
                          mainAxisAlignment:
                              widget.mainAxisAlignment ??
                              MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            if (widget.icon != null) widget.icon!,
                            if (widget.icon != null)
                              SizedBox(width: Spacing.d8),
                            switch (widget.titleExpand) {
                              ButtonTitleExpand.shrink => Flexible(
                                child: child,
                              ),
                              ButtonTitleExpand.expand => Expanded(
                                child: child,
                              ),
                              // A long label, such as a translation, shortens
                              // with an ellipsis where the button has a width
                              // to keep to.
                              ButtonTitleExpand.none => Flexible(child: child),
                            },
                            if (widget.trailingIcon != null) ...[
                              SizedBox(width: Spacing.d8),
                              widget.trailingIcon!,
                            ],
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}
