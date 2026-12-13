import 'package:flutter/material.dart';

import '../../foundation/interaction.dart';
import '../../foundation/theme.dart';
import '../../foundation/tokens.dart';
import 'button.dart';

// A pressed icon button settles to this scale (off under reduced motion).
const double _pressScale = 0.94;

/// Visual weight of a [CbIconButton]; the colors match the [CbButtonKind] of the same name.
enum CbIconButtonKind {
  /// Ink circle (`accent`) with a brass glyph and a brass hairline: header call, chat send.
  primary,

  /// Outline on the ground: map zoom, compare remove.
  secondary,

  /// Bare glyph until hovered: close in a sheet header, clear in a field.
  tertiary,

  /// Brass circle: the one signature icon action, such as send once a message is typed.
  signature,

  /// Frosted circle over a photograph: carousel arrows, lightbox close, share over the gallery.
  onPhoto,
}

CbButtonKind _kindOf(CbIconButtonKind kind) => switch (kind) {
      CbIconButtonKind.primary => CbButtonKind.primary,
      CbIconButtonKind.secondary => CbButtonKind.secondary,
      CbIconButtonKind.tertiary => CbButtonKind.tertiary,
      CbIconButtonKind.signature => CbButtonKind.signature,
      CbIconButtonKind.onPhoto => CbButtonKind.onPhoto,
    };

/// An icon-only circular button. Always give it a [semanticLabel] that names the action and its
/// object: "Next photo of Sample apartment" / "Siguiente foto del Departamento de ejemplo".
///
/// Diameters follow [CbButtonSize]: xsmall 32 (16px glyph), small 36 (20px), medium 44 (24px),
/// large 56 (24px); the hit area is always at least 44. Hover lifts the fill, a press settles it,
/// focus draws the 2px `focus-ring`. A non-null [selected] makes it a toggle button, brass while
/// on. [raised] adds the floating shadow (`shadow-200`) for buttons over photos and maps.
class CbIconButton extends StatelessWidget {
  /// Creates an icon button; [onPressed] null shows the disabled state.
  const CbIconButton({
    super.key,
    required this.icon,
    required this.semanticLabel,
    required this.onPressed,
    this.kind = CbIconButtonKind.primary,
    this.size = CbButtonSize.medium,
    this.raised = false,
    this.selected,
    this.selectedIcon,
    this.badge,
    this.tooltip,
    this.hint,
    this.focusNode,
    this.autofocus = false,
  });

  /// The glyph, from `Icons.*_rounded`.
  final IconData icon;

  /// Spoken label; required because the button has no visible text.
  final String semanticLabel;

  /// Called on tap, Enter or Space. Null shows the disabled state.
  final VoidCallback? onPressed;

  /// Visual weight.
  final CbIconButtonKind kind;

  /// Diameter: xsmall 32, small 36, medium 44, large 56.
  final CbButtonSize size;

  /// Casts the floating shadow (`shadow-200`), for buttons over photos and the map.
  final bool raised;

  /// Toggle state. Non-null makes this a toggle button, announced as pressed or not; true shows
  /// the signature colors and [selectedIcon].
  final bool? selected;

  /// Glyph while [selected] is true, e.g. a filled heart.
  final IconData? selectedIcon;

  /// Overlay at the top-end corner, such as an unread count badge.
  final Widget? badge;

  /// Short text shown on hover and long press: the visible name of the action for pointer users.
  /// Not spoken again; [semanticLabel] is.
  final String? tooltip;

  /// Spoken after the label, e.g. why a press will not add a home: "Compare up to 3 homes".
  final String? hint;

  /// Focus node for keyboard control.
  final FocusNode? focusNode;

  /// Requests focus on first build.
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final c = context.cb;
    final on = selected ?? false;
    final colors = cbButtonColors(context, _kindOf(kind), toggled: on);
    final (dim, glyph) = switch (size) {
      CbButtonSize.xsmall => (CbSize.controlXsmall, CbSize.iconSmall),
      CbButtonSize.small => (CbSize.controlSmall, CbSize.iconMedium),
      CbButtonSize.medium => (CbSize.touchTarget, CbSize.iconLarge),
      CbButtonSize.large => (CbSize.controlLarge, CbSize.iconLarge),
    };
    final duration = context.cbDuration(CbDuration.fast);
    final reduceMotion = context.cbReduceMotion;
    Widget button = CbPressable(
      onPressed: onPressed,
      semanticLabel: semanticLabel,
      hint: hint,
      toggled: selected,
      excludeSemantics: true,
      focusNode: focusNode,
      autofocus: autofocus,
      builder: (context, s) {
        final background = s.pressed ? colors.pressed : (s.hovered ? colors.hover : colors.fill);
        return AnimatedOpacity(
          opacity: onPressed == null ? CbOpacity.disabled : 1,
          duration: duration,
          child: AnimatedScale(
            scale: s.pressed && !reduceMotion ? _pressScale : 1,
            duration: context.cbDuration(CbDuration.instant),
            curve: CbEasing.standard,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                AnimatedContainer(
                  duration: duration,
                  curve: CbEasing.standard,
                  width: dim,
                  height: dim,
                  decoration: BoxDecoration(
                    color: background,
                    shape: BoxShape.circle,
                    border: Border.all(color: s.hovered || s.focused ? colors.edgeActive : colors.edge, width: CbStroke.hairline),
                    boxShadow: raised ? context.cbShadows.s200 : null,
                  ),
                  child: Icon(on ? (selectedIcon ?? icon) : icon, size: glyph, color: colors.icon),
                ),
                if (badge != null) PositionedDirectional(top: -CbSpace.s100, end: -CbSpace.s100, child: badge!),
              ],
            ),
          ),
        );
      },
    );
    if (tooltip != null) {
      button = Tooltip(
        message: tooltip,
        excludeFromSemantics: true,
        waitDuration: context.cbDuration(CbDuration.slow),
        decoration: BoxDecoration(color: c.backgroundInverse, borderRadius: BorderRadius.circular(CbRadius.r200)),
        textStyle: CbType.labelSmall.copyWith(color: c.contentInverse),
        child: button,
      );
    }
    return button;
  }
}
