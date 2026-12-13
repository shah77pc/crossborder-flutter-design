import 'package:flutter/material.dart';

import '../../foundation/format.dart';
import '../../foundation/interaction.dart';
import '../../foundation/locale.dart';
import '../../foundation/theme.dart';
import '../../foundation/tokens.dart';
import '../action/button.dart';
import '../action/link.dart';
import '../feedback/badge.dart';
import '../listing/avatar.dart';

/// Who wrote a chat message.
enum CbChatRole {
  /// The guest browsing the site (the visitor in the staff inbox).
  guest(CbCopy('Guest', 'Huésped')),

  /// The CrossBorder Living team, from the web inbox or from WhatsApp.
  team(CbCopy('CrossBorder team', 'Equipo CrossBorder')),

  /// The AI assistant. Its messages always carry the "AI assistant" label.
  assistant(CbCopy('AI assistant', 'Asistente IA')),

  /// A scripted reply sent when nobody can answer. Always labeled "Automated reply".
  automated(CbCopy('Automated reply', 'Respuesta automática'));

  const CbChatRole(this._name);

  final CbCopy _name;

  /// The default author name for this role: "CrossBorder team" / "Equipo CrossBorder".
  String label(CbLang lang) => _name.resolve(lang);

  /// True for messages written by software; they are always labeled so they are never mistaken
  /// for a person.
  bool get isAutomated => this == assistant || this == automated;
}

/// Which side of the conversation is reading it, and so which messages sit on the end side.
enum CbChatPerspective {
  /// The guest's view: the guest's own messages sit on the end side.
  guest,

  /// The staff inbox: everything the business sends (team, assistant, automated) sits on the end
  /// side and the guest on the start side.
  staff,
}

/// Delivery state of a message the reader sent.
enum CbChatDelivery {
  /// On its way; shows "Sending…" instead of the time.
  sending,

  /// Accepted by the server.
  sent,

  /// Seen by the other side.
  read,

  /// Not delivered; shows "Not sent." and a Retry action.
  failed,
}

// Widest a bubble grows, so long lines stay readable: the guest's panel and the wider staff pane.
const double _guestMaxWidth = 320;
const double _staffMaxWidth = 460;

// Share of the thread width a bubble may take on narrow screens.
const double _widthFactor = 0.82;

// Meta-line glyphs (receipts, the failed mark), matched to `paragraph-xsmall`.
const double _metaIcon = 14;

const _copyYou = CbCopy('You', 'Tú');
const _copySending = CbCopy('Sending…', 'Enviando…');
const _copySent = CbCopy('Sent', 'Enviado');
const _copyRead = CbCopy('Read', 'Leído');
const _copyNotSent = CbCopy('Not sent.', 'No se envió.');
const _copyRetry = CbCopy('Retry', 'Reintentar');
const _copyRetryLabel = CbCopy('Retry sending this message', 'Reintentar el envío de este mensaje');
const _copyViaWhatsApp = CbCopy('via WhatsApp', 'vía WhatsApp');

/// One message in a conversation.
///
/// The reader's own messages sit on the end side on solid `accent` ink; the other side's sit on the
/// start side with an avatar: team replies on `background-tertiary` with a brass start edge,
/// assistant and automated replies on `background-secondary` with a hairline outline and their
/// label, so software never passes for a person. [perspective] decides which side is the reader's.
///
/// The author line names the sender and tags the channel ("via WhatsApp"); follow-ups from the same
/// sender hide it with [showAuthor] and [showAvatar] false (labeled software replies keep their
/// label). The meta line shows the time and, for the reader's messages, sending, sent or read, or
/// "Not sent." with a Retry action when [delivery] is failed. [attachment] (a payment card) sits
/// under the text on the same side.
///
/// Links are off by default. Pass [linkPattern] to turn matching text in business messages into
/// links (never in guest messages, so a guest cannot plant a link for staff or other guests).
class CbChatBubble extends StatelessWidget {
  /// Creates a message bubble.
  const CbChatBubble({
    super.key,
    required this.text,
    required this.role,
    this.perspective = CbChatPerspective.guest,
    this.author,
    this.time,
    this.delivery,
    this.onRetry,
    this.viaWhatsApp = false,
    this.showAuthor = true,
    this.showAvatar = true,
    this.avatar,
    this.attachment,
    this.linkPattern,
    this.linkLabel,
    this.onOpenLink,
  });

  /// The message text. May be empty when [attachment] carries the message.
  final String text;

  /// Who wrote it.
  final CbChatRole role;

  /// Whose view this is; decides which messages sit on the end side.
  final CbChatPerspective perspective;

  /// The author name; defaults to the role's name. In the staff view pass the visitor's code
  /// ("Visitor 3F2A9") for guest messages.
  final String? author;

  /// When the server accepted the message; shown as a time of day. Null hides the meta line
  /// (a greeting written before any message).
  final DateTime? time;

  /// Delivery state, for the reader's own messages.
  final CbChatDelivery? delivery;

  /// Called by Retry on a failed message. Null hides Retry.
  final VoidCallback? onRetry;

  /// A team reply sent from WhatsApp; adds the "via WhatsApp" tag.
  final bool viaWhatsApp;

  /// False for a follow-up from the same sender: hides the author line.
  final bool showAuthor;

  /// False for a follow-up from the same sender: keeps the avatar column empty so bubbles align.
  final bool showAvatar;

  /// Replaces the default avatar (a glyph per role, or the guest's initials in the staff view).
  final Widget? avatar;

  /// Content shown under the text on the same side, such as a payment request card.
  final Widget? attachment;

  /// Text matching this pattern in business messages becomes a link. Null: no links.
  final RegExp? linkPattern;

  /// The visible label for a matched link, e.g. "WhatsApp +1 818 791 8189"; defaults to the match.
  final String Function(String match)? linkLabel;

  /// Opens a matched link.
  final ValueChanged<String>? onOpenLink;

  bool get _mine => switch (perspective) {
        CbChatPerspective.guest => role == CbChatRole.guest,
        CbChatPerspective.staff => role != CbChatRole.guest,
      };

  String _author(CbLang lang) {
    if (perspective == CbChatPerspective.guest && role == CbChatRole.guest) return _copyYou.resolve(lang);
    return author ?? role.label(lang);
  }

  Widget _defaultAvatar() => switch (role) {
        CbChatRole.guest => CbAvatar(name: author, icon: Icons.person_rounded, size: CbAvatarSize.small),
        CbChatRole.team => const CbAvatar(icon: Icons.support_agent_rounded, size: CbAvatarSize.small),
        CbChatRole.assistant => const CbAvatar(icon: Icons.auto_awesome_rounded, size: CbAvatarSize.small),
        CbChatRole.automated => const CbAvatar(icon: Icons.smart_toy_rounded, size: CbAvatarSize.small),
      };

  @override
  Widget build(BuildContext context) {
    final c = context.cb;
    final lang = context.cbLang;
    final mine = _mine;
    final failed = delivery == CbChatDelivery.failed;
    final staff = perspective == CbChatPerspective.staff;

    final tags = <Widget>[
      if (role == CbChatRole.assistant) CbBadge.status(role.label(lang), tone: CbTone.brand, icon: Icons.auto_awesome_rounded),
      if (role == CbChatRole.automated) CbBadge.status(role.label(lang), icon: Icons.smart_toy_rounded),
      if (viaWhatsApp) CbBadge.status(_copyViaWhatsApp.resolve(lang), tone: CbTone.positive, icon: Icons.chat_rounded),
    ];
    // Software replies always show their label, even as follow-ups. The guest's own messages in
    // the guest view need no author line.
    final authorVisible = (showAuthor || role.isAutomated) && (!mine || staff);
    final authorText = role.isAutomated ? null : _author(lang);

    final radius = BorderRadiusDirectional.only(
      topStart: const Radius.circular(CbRadius.r300),
      topEnd: const Radius.circular(CbRadius.r300),
      bottomStart: Radius.circular(mine ? CbRadius.r300 : CbRadius.r100),
      bottomEnd: Radius.circular(mine ? CbRadius.r100 : CbRadius.r300),
    );
    final solid = mine && !failed;
    // Team replies on the start side get a brass edge; a one-sided edge cannot follow rounded
    // corners, so that bubble clips its fill instead of rounding its border.
    final brassEdge = !mine && !failed && role == CbChatRole.team;
    final Color fill;
    final Border? outline;
    if (failed) {
      fill = c.backgroundTertiary;
      outline = Border.all(color: c.negative);
    } else if (solid) {
      fill = c.accent;
      outline = null;
    } else if (role.isAutomated) {
      fill = c.backgroundSecondary;
      outline = Border.all(color: c.borderOpaque);
    } else {
      fill = c.backgroundTertiary;
      outline = null;
    }

    final links = role != CbChatRole.guest && linkPattern != null;
    Widget body = _MessageText(
      text: text,
      pattern: links ? linkPattern : null,
      linkLabel: linkLabel,
      onOpenLink: onOpenLink,
    );
    // On ink the text and any link take the opposite palette, so links stay legible.
    if (solid) body = CbThemeIsland(brightness: context.cbIsDark ? Brightness.light : Brightness.dark, child: body);

    const padding = EdgeInsets.symmetric(horizontal: CbSpace.s300, vertical: CbSpace.s200);
    final Widget box = brassEdge
        ? ClipRRect(
            borderRadius: radius.resolve(Directionality.of(context)),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: fill,
                border: BorderDirectional(start: BorderSide(color: c.brass, width: CbStroke.thick)),
              ),
              child: Padding(padding: padding, child: body),
            ),
          )
        : Container(
            padding: padding,
            decoration: BoxDecoration(color: fill, border: outline, borderRadius: radius),
            child: body,
          );

    final maxBubble = staff ? _staffMaxWidth : _guestMaxWidth;
    final shaped = LayoutBuilder(builder: (context, constraints) {
      final maxWidth = (constraints.maxWidth * _widthFactor).clamp(0.0, maxBubble);
      return ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Column(crossAxisAlignment: mine ? CrossAxisAlignment.end : CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          if (text.isNotEmpty) box,
          if (attachment != null) ...[
            if (text.isNotEmpty) const SizedBox(height: CbSpace.s200),
            attachment!,
          ],
        ]),
      );
    });

    final time = this.time;
    final timeText = time == null ? null : CbFormat.time(lang, time);
    final metaColor = c.contentSecondary;
    final metaStyle = CbType.paragraphXsmall.copyWith(color: metaColor);
    final Widget? meta;
    if (failed) {
      meta = Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: CbSpace.s100, children: [
        Icon(Icons.error_rounded, size: _metaIcon, color: c.negative),
        ExcludeSemantics(child: Text(_copyNotSent.resolve(lang), style: CbType.paragraphXsmall.copyWith(color: c.negative))),
        if (onRetry != null)
          CbButton(
            label: _copyRetry.resolve(lang),
            semanticLabel: _copyRetryLabel.resolve(lang),
            onPressed: onRetry,
            kind: CbButtonKind.tertiary,
            size: CbButtonSize.xsmall,
            leadingIcon: Icons.refresh_rounded,
          ),
      ]);
    } else if (delivery == CbChatDelivery.sending || timeText != null) {
      final receipt = switch (delivery) {
        CbChatDelivery.sending => Icons.schedule_rounded,
        CbChatDelivery.read => Icons.done_all_rounded,
        CbChatDelivery.sent => Icons.done_rounded,
        _ => null,
      };
      meta = ExcludeSemantics(
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(delivery == CbChatDelivery.sending ? _copySending.resolve(lang) : timeText!, style: CbType.tabular(metaStyle)),
          if (mine && receipt != null) ...[
            const SizedBox(width: CbSpace.s100),
            Icon(receipt, size: _metaIcon, color: metaColor),
          ],
        ]),
      );
    } else {
      meta = null;
    }

    // One spoken line per message: who, channel, the text, then its time or state.
    final state = switch (delivery) {
      CbChatDelivery.sending => _copySending.resolve(lang),
      CbChatDelivery.failed => _copyNotSent.resolve(lang),
      CbChatDelivery.read when mine => [?timeText, _copyRead.resolve(lang)].join(', '),
      CbChatDelivery.sent when mine => [?timeText, _copySent.resolve(lang)].join(', '),
      _ => timeText,
    };
    final prefix = [
      if (role.isAutomated) ...[role.label(lang), ?author] else _author(lang),
      if (viaWhatsApp) _copyViaWhatsApp.resolve(lang),
    ].join(', ');

    final column = Column(crossAxisAlignment: mine ? CrossAxisAlignment.end : CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      if (authorVisible && (authorText != null || tags.isNotEmpty)) ...[
        ExcludeSemantics(
          child: Wrap(
            spacing: CbSpace.s200,
            runSpacing: CbSpace.s100,
            alignment: mine ? WrapAlignment.end : WrapAlignment.start,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (authorText != null) Text(authorText, style: CbType.labelSmall.copyWith(color: c.contentSecondary)),
              ...tags,
            ],
          ),
        ),
        const SizedBox(height: CbSpace.s100),
      ],
      // The message reads as one line: the label carries who and when, the text follows, and any
      // link inside stays its own focusable node.
      Semantics(
        container: true,
        label: prefix,
        value: state,
        child: shaped,
      ),
      if (meta != null) ...[const SizedBox(height: CbSpace.s100), meta],
    ]);

    return Padding(
      padding: const EdgeInsets.only(bottom: CbSpace.s200),
      child: Row(
        mainAxisAlignment: mine ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!mine) ...[
            SizedBox(
              width: CbAvatarSize.small.diameter,
              child: showAvatar ? ExcludeSemantics(child: avatar ?? _defaultAvatar()) : null,
            ),
            const SizedBox(width: CbSpace.s200),
          ],
          Flexible(child: column),
        ],
      ),
    );
  }
}

/// Message text with matches of [pattern] turned into inline links.
class _MessageText extends StatelessWidget {
  const _MessageText({required this.text, required this.pattern, this.linkLabel, this.onOpenLink});

  final String text;
  final RegExp? pattern;
  final String Function(String match)? linkLabel;
  final ValueChanged<String>? onOpenLink;

  @override
  Widget build(BuildContext context) {
    final style = CbType.paragraphMedium.copyWith(color: context.cb.contentPrimary);
    final matches = pattern?.allMatches(text).toList() ?? const <RegExpMatch>[];
    if (matches.isEmpty) return Text(text, style: style);
    final spans = <InlineSpan>[];
    var offset = 0;
    for (final m in matches) {
      if (m.start > offset) spans.add(TextSpan(text: text.substring(offset, m.start)));
      final match = m.group(0)!;
      final open = onOpenLink;
      spans.add(WidgetSpan(
        alignment: PlaceholderAlignment.baseline,
        baseline: TextBaseline.alphabetic,
        child: CbLink(
          label: linkLabel?.call(match) ?? match,
          external: true,
          inline: true,
          style: style,
          onPressed: open == null ? null : () => open(match),
        ),
      ));
      offset = m.end;
    }
    if (offset < text.length) spans.add(TextSpan(text: text.substring(offset)));
    return Text.rich(TextSpan(style: style, children: spans));
  }
}
