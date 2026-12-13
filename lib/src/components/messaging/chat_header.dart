import 'package:flutter/material.dart';

import '../../foundation/format.dart';
import '../../foundation/locale.dart';
import '../../foundation/theme.dart';
import '../../foundation/tokens.dart';
import '../action/button.dart';
import '../action/icon_button.dart';
import '../listing/avatar.dart';

const _copyClose = CbCopy('Close chat', 'Cerrar chat');
const _copyMinimize = CbCopy('Minimize chat', 'Minimizar chat');

/// The top of a chat panel: who the guest is talking to, whether they can answer now, and the
/// panel's controls.
///
/// Anatomy: the team avatar with its presence dot, the [title] as a heading, a status line
/// ("Online · usually replies in minutes" / "En línea · suele responder en minutos") announced when
/// it changes, optional [actions] (a WhatsApp hand-off link) and minimize and close buttons. A
/// hairline separates it from the thread.
class CbChatHeader extends StatelessWidget {
  /// Creates the header.
  const CbChatHeader({
    super.key,
    required this.title,
    this.presence = CbPresence.online,
    this.status,
    this.avatar,
    this.actions = const [],
    this.onMinimize,
    this.onClose,
  });

  /// Who the guest is talking to: "CrossBorder Living".
  final String title;

  /// Whether the team can answer now.
  final CbPresence presence;

  /// What the presence means for the guest: "usually replies in minutes" / "suele responder en
  /// minutos". Shown after the presence word.
  final String? status;

  /// Replaces the team avatar.
  final Widget? avatar;

  /// Extra controls before minimize and close, such as a WhatsApp hand-off.
  final List<Widget> actions;

  /// Shows a minimize button; the panel collapses to the launcher.
  final VoidCallback? onMinimize;

  /// Shows a close button.
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final c = context.cb;
    final lang = context.cbLang;
    final status = this.status;
    final line = [CbFormat.capitalize(presence.label(lang)), ?status].join(' · ');
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(CbSpace.s400, CbSpace.s300, CbSpace.s200, CbSpace.s300),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.borderSubtle, width: CbStroke.hairline))),
      child: Row(children: [
        ExcludeSemantics(child: avatar ?? CbAvatar(icon: Icons.support_agent_rounded, presence: presence, ringColor: c.backgroundPrimary)),
        const SizedBox(width: CbSpace.s300),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Semantics(header: true, child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: CbType.headingSmall.copyWith(color: c.contentPrimary))),
            Semantics(
              liveRegion: true,
              child: Text(line, maxLines: 2, overflow: TextOverflow.ellipsis, style: CbType.paragraphSmall.copyWith(color: c.contentSecondary)),
            ),
          ]),
        ),
        ...actions,
        if (onMinimize != null)
          CbIconButton(
            icon: Icons.remove_rounded,
            semanticLabel: _copyMinimize.resolve(lang),
            kind: CbIconButtonKind.tertiary,
            size: CbButtonSize.medium,
            onPressed: onMinimize,
          ),
        if (onClose != null)
          CbIconButton(
            icon: Icons.close_rounded,
            semanticLabel: _copyClose.resolve(lang),
            kind: CbIconButtonKind.tertiary,
            size: CbButtonSize.medium,
            onPressed: onClose,
          ),
      ]),
    );
  }
}
