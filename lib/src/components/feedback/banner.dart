import 'package:flutter/material.dart';

import '../../foundation/interaction.dart';
import '../../foundation/locale.dart';
import '../../foundation/theme.dart';
import '../../foundation/tokens.dart';
import '../surfaces/dismiss_button.dart';

const CbCopy _dismissCopy = CbCopy('Dismiss', 'Descartar');

/// A message that stays on the page until the situation changes or the guest dismisses it:
/// "Border waits are updating" / "Actualizando tiempos de espera", "This payment expired" /
/// "Este pago expiró", "Chat is offline; write us on WhatsApp" / "El chat no está disponible;
/// escríbenos por WhatsApp".
///
/// Anatomy: a tone icon (always, so meaning never rests on color), an optional [title], the
/// [message], an optional text action and an optional dismiss button, on the tone's subtle fill.
/// Inline banners sit in the content with `radius-300`; [fullBleed] banners span the page edge
/// to edge with no corners. Banners that appear after the page loads are announced ([live]).
class CbBanner extends StatelessWidget {
  /// Creates a banner.
  const CbBanner({
    super.key,
    this.title,
    required this.message,
    this.tone = CbTone.info,
    this.icon,
    this.actionLabel,
    this.onAction,
    this.onDismiss,
    this.fullBleed = false,
    this.live = true,
  });

  /// A few words in `label-medium`: "Payment expired" / "Pago expirado".
  final String? title;

  /// One or two sentences: what happened and what to do.
  final String message;

  /// info (default), positive, warning, negative, or brand for CrossBorder announcements.
  final CbTone tone;

  /// Overrides the tone's icon.
  final IconData? icon;

  /// One action, as text under the message: "Try again" / "Reintentar".
  final String? actionLabel;

  /// Called by the action.
  final VoidCallback? onAction;

  /// Shows a dismiss button.
  final VoidCallback? onDismiss;

  /// Edge to edge, no corners: a page-level notice under the header.
  final bool fullBleed;

  /// Announces the banner when it appears.
  final bool live;

  @override
  Widget build(BuildContext context) {
    final t = cbToneColors(context, tone);
    return Semantics(
      container: true,
      liveRegion: live,
      child: Container(
        decoration: BoxDecoration(
          color: t.background,
          borderRadius: fullBleed ? null : BorderRadius.circular(CbRadius.r300),
        ),
        padding: EdgeInsetsDirectional.fromSTEB(CbSpace.s400, CbSpace.s300, onDismiss == null ? CbSpace.s400 : CbSpace.s100, CbSpace.s300),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            // Lines the 20px icon up with the first text line.
            padding: const EdgeInsets.only(top: CbSpace.s0),
            child: Icon(icon ?? cbToneIcon(tone), size: CbSize.iconMedium, color: t.foreground),
          ),
          const SizedBox(width: CbSpace.s300),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              if (title != null) Text(title!, style: CbType.labelMedium.copyWith(color: t.foreground)),
              Text(message, style: CbType.paragraphSmall.copyWith(color: context.cb.contentPrimary)),
              if (actionLabel != null) ...[
                const SizedBox(height: CbSpace.s100),
                _BannerAction(label: actionLabel!, onPressed: onAction, color: t.foreground),
              ],
            ]),
          ),
          if (onDismiss != null)
            Transform.translate(
              // Centers the 44px target on the first text line.
              offset: const Offset(0, -CbSpace.s300 + CbSpace.s0),
              child: CbDismissButton(onPressed: onDismiss!, color: t.foreground, semanticLabel: _dismissCopy.of(context)),
            ),
        ]),
      ),
    );
  }
}

// The banner's text action: SemiBold tone text with a hover underline, a 44px target.
class _BannerAction extends StatelessWidget {
  const _BannerAction({required this.label, required this.onPressed, required this.color});

  final String label;
  final VoidCallback? onPressed;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CbPressable(
      onPressed: onPressed,
      semanticLabel: label,
      excludeSemantics: true,
      borderRadius: BorderRadius.circular(CbRadius.r100),
      minSize: const Size(CbSize.touchTarget, CbSize.touchTarget),
      builder: (context, s) => Text(
        label,
        style: CbType.labelMedium.copyWith(
          color: color,
          decoration: s.active ? TextDecoration.underline : TextDecoration.none,
          decorationColor: color,
        ),
      ),
    );
  }
}
