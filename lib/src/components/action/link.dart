import 'package:flutter/material.dart';

import '../../foundation/interaction.dart';
import '../../foundation/locale.dart';
import '../../foundation/theme.dart';
import '../../foundation/tokens.dart';

// How far the glyph nudges on hover and focus, as a share of its size (about 2px).
const double _nudge = 0.15;

// How far hover and focus dim the text toward content-secondary.
const double _dim = 0.4;

// The glyph is this much larger than the text size, so it reads as a mark, not a letter.
const double _glyphExtra = 2;

/// A text link: `content-primary` text at SemiBold with a small trailing brass glyph and no
/// underline at rest. The weight and the glyph mark it as a link without relying on color.
///
/// Hover and keyboard focus dim the text slightly, nudge the glyph the way it points (`fast`,
/// off under reduced motion) and draw a 2px brass underline; focus also shows the 2px
/// `focus-ring`. [external] links use the arrow-out glyph and add the hint "Opens in a new tab" /
/// "Se abre en una pestaña nueva". Links navigate; use a [CbButton] for actions that change state.
class CbLink extends StatelessWidget {
  /// Creates a link; [onPressed] null shows the disabled state.
  const CbLink({
    super.key,
    required this.label,
    required this.onPressed,
    this.external = false,
    this.inline = false,
    this.leading = false,
    this.icon,
    this.style,
    this.semanticLabel,
    this.focusNode,
  });

  /// Names the destination: "The building" / "El edificio", "Open listing" / "Ver anuncio".
  final String label;

  /// Called on tap, Enter or Space. Null shows the disabled state.
  final VoidCallback? onPressed;

  /// Uses the arrow-out glyph and adds the "opens in a new tab" hint.
  final bool external;

  /// Takes the paragraph size, wraps with the text and drops the 44px minimum hit area. Use only
  /// inside running text.
  final bool inline;

  /// Puts the glyph first, pointing back, for links that return to a previous page: "All
  /// apartments" / "Todos los departamentos".
  final bool leading;

  /// Replaces the glyph, e.g. a chevron in a breadcrumb.
  final IconData? icon;

  /// Overrides the text size; color and weight always come from the link.
  final TextStyle? style;

  /// Overrides the spoken label when the visible one needs context: "All apartments, Similar
  /// homes".
  final String? semanticLabel;

  /// Focus node for keyboard control.
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final c = context.cb;
    final base = style ?? (inline ? CbType.paragraphMedium : CbType.labelMedium);
    final glyph = icon ?? (external ? Icons.north_east_rounded : (leading ? Icons.arrow_back_rounded : Icons.arrow_forward_rounded));
    final nudge = external ? const Offset(_nudge, -_nudge) : Offset(leading ? -_nudge : _nudge, 0);
    final duration = context.cbDuration(CbDuration.fast);
    return CbPressable(
      onPressed: onPressed,
      semanticLabel: semanticLabel ?? label,
      hint: external ? const CbCopy('Opens in a new tab', 'Se abre en una pestaña nueva').of(context) : null,
      link: true,
      excludeSemantics: true,
      focusNode: focusNode,
      minSize: inline ? Size.zero : const Size(CbSize.touchTarget, CbSize.touchTarget),
      borderRadius: BorderRadius.circular(CbRadius.r100),
      builder: (context, s) {
        final lit = s.active || s.focused;
        final text = Flexible(
          child: Text(
            label,
            maxLines: inline ? null : 1,
            overflow: inline ? null : TextOverflow.ellipsis,
            style: base.copyWith(
              color: lit ? Color.lerp(c.contentPrimary, c.contentSecondary, _dim) : c.contentPrimary,
              fontWeight: FontWeight.w600,
              fontVariations: const [FontVariation('wght', 600)],
              decoration: lit ? TextDecoration.underline : TextDecoration.none,
              decorationColor: c.brass,
              decorationThickness: CbStroke.thick,
            ),
          ),
        );
        final mark = Padding(
          padding: leading ? const EdgeInsetsDirectional.only(end: CbSpace.s100) : const EdgeInsetsDirectional.only(start: CbSpace.s100),
          child: AnimatedSlide(
            offset: lit ? nudge : Offset.zero,
            duration: duration,
            curve: CbEasing.standard,
            child: Icon(glyph, size: (base.fontSize ?? CbSize.iconSmall) + _glyphExtra, color: c.brass),
          ),
        );
        return AnimatedOpacity(
          opacity: onPressed == null ? CbOpacity.disabled : 1,
          duration: duration,
          child: Row(mainAxisSize: MainAxisSize.min, children: leading ? [mark, text] : [text, mark]),
        );
      },
    );
  }
}
