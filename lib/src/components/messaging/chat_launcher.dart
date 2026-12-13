import 'package:flutter/material.dart';

import '../../foundation/format.dart';
import '../../foundation/interaction.dart';
import '../../foundation/locale.dart';
import '../../foundation/theme.dart';
import '../../foundation/tokens.dart';
import '../action/button.dart';
import '../feedback/badge.dart';

// A pressed launcher settles to this scale (off under reduced motion).
const double _pressedScale = 0.96;

/// The floating button that opens and closes the chat panel: an ink pill with a brass glyph,
/// a brass hairline and the floating shadow, labeled "Chat with us" / "Escríbenos". A brass count
/// shows unread replies. [compact] makes it a 56px circle with the glyph only (phones, where the
/// label would cover content).
///
/// Announced as a button that expands the chat ([expanded]), with the unread count in its label:
/// "Chat with us, 2 unread replies".
class CbChatLauncher extends StatelessWidget {
  /// Creates the launcher; [onPressed] null shows it disabled.
  const CbChatLauncher({
    super.key,
    required this.label,
    required this.onPressed,
    this.expanded = false,
    this.unread = 0,
    this.compact = false,
    this.semanticLabel,
    this.focusNode,
  });

  /// Visible text: "Chat with us" / "Escríbenos".
  final String label;

  /// Opens or closes the panel.
  final VoidCallback? onPressed;

  /// The panel is open: the glyph becomes a chevron and the button is announced as expanded.
  final bool expanded;

  /// Replies waiting; zero hides the count.
  final int unread;

  /// A 56px circle with the glyph only.
  final bool compact;

  /// Replaces the spoken label built from [label] and [unread].
  final String? semanticLabel;

  /// Focus returns here when the panel closes.
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final lang = context.cbLang;
    final colors = cbButtonColors(context, CbButtonKind.primary);
    final unreadText = CbFormat.count(lang, unread, const CbCopy('unread reply', 'respuesta sin leer'), const CbCopy('unread replies', 'respuestas sin leer'));
    final spoken = semanticLabel ?? (unread > 0 ? '$label, $unreadText' : label);
    final duration = context.cbDuration(CbDuration.fast);
    final reduce = context.cbReduceMotion;

    return CbPressable(
      onPressed: onPressed,
      semanticLabel: spoken,
      expanded: expanded,
      excludeSemantics: true,
      focusNode: focusNode,
      borderRadius: BorderRadius.circular(CbRadius.pill),
      builder: (context, s) {
        final glyph = Icon(
          expanded ? Icons.keyboard_arrow_down_rounded : Icons.chat_bubble_rounded,
          size: CbSize.iconMedium,
          color: s.enabled ? colors.icon : colors.icon.withValues(alpha: CbOpacity.disabled),
        );
        final pill = AnimatedContainer(
          duration: duration,
          curve: CbEasing.standard,
          height: compact ? CbSize.controlLarge : CbSize.controlMedium,
          width: compact ? CbSize.controlLarge : null,
          padding: compact ? null : const EdgeInsets.symmetric(horizontal: CbSpace.s500),
          // Only the circle centers its glyph; the pill hugs its label.
          alignment: compact ? Alignment.center : null,
          decoration: BoxDecoration(
            color: s.hovered && !s.pressed ? colors.hover : colors.fill,
            borderRadius: BorderRadius.circular(CbRadius.pill),
            border: Border.all(color: s.hovered || s.focused ? colors.edgeActive : colors.edge, width: CbStroke.hairline),
            boxShadow: context.cbShadows.s200,
          ),
          child: compact
              ? glyph
              : Row(mainAxisSize: MainAxisSize.min, children: [
                  glyph,
                  const SizedBox(width: CbSpace.s200),
                  Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: CbType.labelMedium.copyWith(color: colors.label))),
                ]),
        );
        return AnimatedScale(
          scale: s.pressed && !reduce ? _pressedScale : 1,
          duration: duration,
          curve: CbEasing.standard,
          child: CbBadgeAnchor(
            badge: unread > 0 ? CbBadge.count(unread, tone: CbTone.signature) : null,
            ringColor: context.cb.backgroundPrimary,
            child: pill,
          ),
        );
      },
    );
  }
}
