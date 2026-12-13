import 'package:flutter/material.dart';

import '../../foundation/color_math.dart';
import '../../foundation/locale.dart';
import '../../foundation/theme.dart';
import '../../foundation/tokens.dart';
import '../action/button.dart';
import '../action/icon_button.dart';

// How far hover moves the WhatsApp fill away from its label color.
const double _whatsAppHover = 0.12;

const _copyWhatsApp = CbCopy('WhatsApp', 'WhatsApp');
const _copyWhatsAppHint = CbCopy('Opens WhatsApp', 'Abre WhatsApp');
const _copyCall = CbCopy('Call', 'Llamar');
const _copyChat = CbCopy('Live chat', 'Chat en vivo');

/// The ways to reach the CrossBorder team, side by side: WhatsApp, a phone call and live chat.
///
/// WhatsApp is the main action, on the `whatsapp` role color with a chat glyph (never the
/// WhatsApp logo); call and chat are secondary. The call button shows [phoneDisplay] when given
/// ("+1 202 555 0142") so guests can read the number. The group stacks vertically on its own when
/// the labels no longer fit side by side, as Spanish labels often do. [compact] shows icon buttons
/// only, for tight toolbars; their labels are still spoken and shown as tooltips. Pass only the
/// callbacks for the channels you offer.
class CbContactActions extends StatelessWidget {
  /// Creates the group.
  const CbContactActions({
    super.key,
    this.onWhatsApp,
    this.onCall,
    this.onChat,
    this.phoneDisplay,
    this.axis = Axis.horizontal,
    this.compact = false,
  });

  /// Opens a WhatsApp conversation with the team, usually with a prefilled message.
  final VoidCallback? onWhatsApp;

  /// Starts a phone call.
  final VoidCallback? onCall;

  /// Opens the live chat panel.
  final VoidCallback? onChat;

  /// The phone number as people read it: "+1 202 555 0142".
  final String? phoneDisplay;

  /// Lays the buttons out in a row (stacking when they do not fit) or a column.
  final Axis axis;

  /// Icon buttons only.
  final bool compact;

  /// The `whatsapp` role applied to a primary button: fill, hover and a label and glyph that keep
  /// their contrast on it.
  static CbColors _whatsAppColors(CbColors c) {
    final onDark = c.contentOnWhatsapp.computeLuminance() > 0.5;
    return c.copyWith(
      accent: c.whatsapp,
      accentHover: cbLerpOklch(c.whatsapp, onDark ? const Color(0xFF000000) : const Color(0xFFFFFFFF), _whatsAppHover),
      contentOnAccent: c.contentOnWhatsapp,
      // The primary button's hairline and glyph are brass; on WhatsApp green they take the
      // label color instead, so the glyph reads as part of the label.
      brass: c.contentOnWhatsapp,
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.cb;
    final lang = context.cbLang;
    final phone = phoneDisplay;
    final callLabel = phone ?? _copyCall.resolve(lang);
    final callSpoken = phone == null ? _copyCall.resolve(lang) : '${_copyCall.resolve(lang)} $phone';
    Widget whatsApp(Widget button) => CbThemeIsland(
          brightness: context.cbIsDark ? Brightness.dark : Brightness.light,
          colors: _whatsAppColors(c),
          child: button,
        );

    if (compact) {
      return Row(mainAxisSize: MainAxisSize.min, children: [
        if (onWhatsApp != null)
          whatsApp(CbIconButton(
            icon: Icons.chat_rounded,
            semanticLabel: _copyWhatsApp.resolve(lang),
            tooltip: _copyWhatsApp.resolve(lang),
            onPressed: onWhatsApp,
          )),
        if (onCall != null) ...[
          const SizedBox(width: CbSpace.s200),
          CbIconButton(icon: Icons.call_rounded, semanticLabel: callSpoken, tooltip: callLabel, kind: CbIconButtonKind.secondary, onPressed: onCall),
        ],
        if (onChat != null) ...[
          const SizedBox(width: CbSpace.s200),
          CbIconButton(icon: Icons.forum_rounded, semanticLabel: _copyChat.resolve(lang), tooltip: _copyChat.resolve(lang), kind: CbIconButtonKind.secondary, onPressed: onChat),
        ],
      ]);
    }

    // A button group puts its last child at the trailing end of a row and on top when stacked,
    // so WhatsApp, the main action, goes last.
    return CbButtonGroup(axis: axis, children: [
      if (onChat != null)
        CbButton(
          label: _copyChat.resolve(lang),
          kind: CbButtonKind.secondary,
          leadingIcon: Icons.forum_rounded,
          onPressed: onChat,
          fullWidth: true,
        ),
      if (onCall != null)
        CbButton(
          label: callLabel,
          semanticLabel: callSpoken,
          kind: CbButtonKind.secondary,
          leadingIcon: Icons.call_rounded,
          onPressed: onCall,
          fullWidth: true,
        ),
      if (onWhatsApp != null)
        whatsApp(CbButton(
          label: _copyWhatsApp.resolve(lang),
          hint: _copyWhatsAppHint.resolve(lang),
          leadingIcon: Icons.chat_rounded,
          onPressed: onWhatsApp,
          fullWidth: true,
        )),
    ]);
  }
}
