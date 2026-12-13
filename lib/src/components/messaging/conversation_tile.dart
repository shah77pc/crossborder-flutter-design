import 'package:flutter/material.dart';

import '../../foundation/format.dart';
import '../../foundation/interaction.dart';
import '../../foundation/locale.dart';
import '../../foundation/theme.dart';
import '../../foundation/tokens.dart';
import '../feedback/badge.dart';
import '../listing/avatar.dart';

// Width of the brass rail on the selected row; the same rail as a selected CbListItem.
const double _rail = 3;

const _copyViaWhatsApp = CbCopy('WhatsApp', 'WhatsApp');
const _copyAssistantPaused = CbCopy('AI paused', 'IA en pausa');
const _copyLastMessage = CbCopy('last message', 'último mensaje');

/// One conversation in the staff inbox: the visitor's avatar with presence, their code, how long
/// ago they were active, the last message and tags for the channel (WhatsApp), a paused assistant
/// and the unread count. Unread conversations show the preview in `content-primary`.
///
/// The whole row is one button, announced in one sentence ("Visitor 3F2A9, online, 2 unread, last
/// message: Is parking included?, 5 min ago, WhatsApp"), selected while its conversation is open.
/// The selected row has the `background-tertiary` fill and a brass start rail, like a selected
/// list row; the title and time share the first line and the tags share the second, which a plain
/// list row does not lay out.
class CbConversationTile extends StatelessWidget {
  /// Creates the row; [onPressed] null shows it disabled.
  const CbConversationTile({
    super.key,
    required this.title,
    required this.onPressed,
    this.preview,
    this.lastActivity,
    this.now,
    this.unread = 0,
    this.presence = CbPresence.offline,
    this.selected = false,
    this.viaWhatsApp = false,
    this.assistantPaused = false,
    this.tags = const [],
    this.avatar,
    this.focusNode,
  });

  /// The visitor's display name or code: "Visitor 3F2A9".
  final String title;

  /// Opens the conversation.
  final VoidCallback? onPressed;

  /// The last message, or what the visitor is doing: "Browsing Sample apartment".
  final String? preview;

  /// When the visitor was last active; shown as "5 min ago" / "hace 5 min".
  final DateTime? lastActivity;

  /// The current time for [lastActivity]; defaults to the clock.
  final DateTime? now;

  /// Visitor messages the team has not read.
  final int unread;

  /// Whether the visitor has the site open.
  final CbPresence presence;

  /// This conversation is open in the thread pane.
  final bool selected;

  /// The conversation continued on WhatsApp.
  final bool viaWhatsApp;

  /// The team paused the AI assistant here.
  final bool assistantPaused;

  /// More status pills, after the built-in ones.
  final List<Widget> tags;

  /// Replaces the avatar built from [title] and [presence].
  final Widget? avatar;

  /// Lets the inbox return focus here from the thread.
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final lang = context.cbLang;
    final activity = lastActivity;
    final time = activity == null ? null : CbFormat.relative(lang, activity, now: now);
    final unreadText = CbFormat.count(lang, unread, const CbCopy('unread', 'sin leer'), const CbCopy('unread', 'sin leer'));
    final spoken = [
      title,
      presence.label(lang),
      if (unread > 0) unreadText,
      if (preview != null) '${_copyLastMessage.resolve(lang)}: $preview',
      ?time,
      if (viaWhatsApp) _copyViaWhatsApp.resolve(lang),
      if (assistantPaused) _copyAssistantPaused.resolve(lang),
    ].join(', ');

    return CbPressable(
      onPressed: onPressed,
      focusNode: focusNode,
      selected: selected,
      semanticLabel: spoken,
      excludeSemantics: true,
      centered: false,
      borderRadius: BorderRadius.zero,
      builder: (context, s) => _row(context, s, time, unreadText),
    );
  }

  Widget _row(BuildContext context, CbInteraction s, String? time, String unreadText) {
    final c = context.cb;
    final lang = context.cbLang;
    final fill = selected || s.active ? c.backgroundTertiary : c.backgroundTertiary.withValues(alpha: 0);
    final preview = this.preview;
    final pills = <Widget>[
      if (viaWhatsApp) CbBadge.status(_copyViaWhatsApp.resolve(lang), tone: CbTone.positive, icon: Icons.chat_rounded),
      if (assistantPaused) CbBadge.status(_copyAssistantPaused.resolve(lang), tone: CbTone.warning, icon: Icons.pause_rounded),
      ...tags,
      if (unread > 0) CbBadge.count(unread, tone: CbTone.accent, semanticLabel: unreadText),
    ];
    return AnimatedContainer(
      duration: context.cbDuration(CbDuration.fast),
      curve: CbEasing.standard,
      decoration: BoxDecoration(
        color: fill,
        border: BorderDirectional(start: BorderSide(color: selected ? c.brass : c.brass.withValues(alpha: 0), width: _rail)),
      ),
      padding: const EdgeInsetsDirectional.fromSTEB(CbSpace.s400 - _rail, CbSpace.s300, CbSpace.s400, CbSpace.s300),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        avatar ?? CbAvatar(name: title, presence: presence, ringColor: selected || s.active ? c.backgroundTertiary : c.backgroundPrimary),
        const SizedBox(width: CbSpace.s300),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Row(children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: (unread > 0 ? CbType.labelLarge : CbType.labelMedium).copyWith(color: c.contentPrimary),
                ),
              ),
              if (time != null) ...[
                const SizedBox(width: CbSpace.s200),
                Text(time, maxLines: 1, style: CbType.tabular(CbType.paragraphXsmall).copyWith(color: c.contentSecondary)),
              ],
            ]),
            const SizedBox(height: CbSpace.s100),
            Row(children: [
              Expanded(
                child: Text(
                  preview ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: CbType.paragraphSmall.copyWith(color: unread > 0 ? c.contentPrimary : c.contentSecondary),
                ),
              ),
              for (final pill in pills) ...[const SizedBox(width: CbSpace.s200), pill],
            ]),
          ]),
        ),
      ]),
    );
  }
}
