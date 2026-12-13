import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/format.dart';
import '../../foundation/interaction.dart';
import '../../foundation/locale.dart';
import '../../foundation/theme.dart';
import '../../foundation/tokens.dart';
import '../action/button.dart';
import '../listing/avatar.dart';
import 'chat_bubble.dart';
import 'typing_indicator.dart';

/// One message for a [CbChatThread].
@immutable
class CbChatEntry {
  /// Creates an entry.
  const CbChatEntry({
    required this.id,
    required this.role,
    required this.text,
    required this.time,
    this.author,
    this.delivery,
    this.viaWhatsApp = false,
    this.attachment,
  });

  /// Stable id, unique in the thread; keeps each bubble's state across updates.
  final String id;

  /// Who wrote it.
  final CbChatRole role;

  /// The message text.
  final String text;

  /// When the server accepted it.
  final DateTime time;

  /// Author name; defaults to the role's name (see [CbChatBubble.author]).
  final String? author;

  /// Delivery state, for the reader's own messages.
  final CbChatDelivery? delivery;

  /// A team reply sent from WhatsApp.
  final bool viaWhatsApp;

  /// Content under the text, such as a payment card.
  final Widget? attachment;
}

// Messages from the same sender within this gap read as one run: one author line, one avatar.
const Duration _groupGap = Duration(minutes: 5);

// Scrolled further than this from the newest message, the thread stops following new messages
// and offers the jump-to-latest button instead.
const double _followSlack = 48;

// Page Up / Page Down scroll this share of the visible height.
const double _pageShare = 0.8;

const _copyConversation = CbCopy('Conversation', 'Conversación');
const _copyNewMessages = CbCopy('New messages', 'Mensajes nuevos');

/// A scrolling conversation: messages oldest to newest with day separators, follow-up grouping
/// (one author line and avatar per run from the same sender within five minutes), an optional
/// [greeting] first and a typing indicator last.
///
/// The thread follows the newest message while the reader is at the bottom. Scrolled up, it stays
/// put and shows a "New messages" button when replies arrive. Replies from the other side are
/// announced politely ("CrossBorder team: See you Friday"). The thread is one tab stop with a focus
/// ring; Page Up / Page Down and Home / End scroll it, and links and Retry inside it stay focusable.
class CbChatThread extends StatefulWidget {
  /// Creates a thread.
  const CbChatThread({
    super.key,
    required this.entries,
    this.perspective = CbChatPerspective.guest,
    this.greeting,
    this.typing = false,
    this.typingLabel,
    this.onRetry,
    this.linkPattern,
    this.linkLabel,
    this.onOpenLink,
    this.controller,
    this.padding = const EdgeInsets.all(CbSpace.s400),
    this.now,
  });

  /// The messages, oldest first.
  final List<CbChatEntry> entries;

  /// Whose view this is; see [CbChatBubble.perspective].
  final CbChatPerspective perspective;

  /// Shown before the first message, e.g. a team greeting bubble without a time.
  final Widget? greeting;

  /// Shows the typing indicator after the last message.
  final bool typing;

  /// Spoken when the typing indicator appears; see [CbTypingIndicator.semanticLabel].
  final String? typingLabel;

  /// Called by Retry on a failed message.
  final ValueChanged<CbChatEntry>? onRetry;

  /// See [CbChatBubble.linkPattern].
  final RegExp? linkPattern;

  /// See [CbChatBubble.linkLabel].
  final String Function(String match)? linkLabel;

  /// See [CbChatBubble.onOpenLink].
  final ValueChanged<String>? onOpenLink;

  /// Scroll position; the thread makes its own when null. Offset 0 is the newest message.
  final ScrollController? controller;

  /// Space around the messages.
  final EdgeInsetsGeometry padding;

  /// The current time, for "Today" and "Yesterday" separators; defaults to the clock.
  final DateTime? now;

  @override
  State<CbChatThread> createState() => _CbChatThreadState();
}

class _CbChatThreadState extends State<CbChatThread> {
  ScrollController? _own;
  final FocusNode _focus = FocusNode(debugLabel: 'CbChatThread');
  bool _focused = false;
  bool _unseen = false;

  ScrollController get _scroll => widget.controller ?? (_own ??= ScrollController());

  bool get _following => !_scroll.hasClients || _scroll.offset <= _followSlack;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  @override
  void didUpdateWidget(CbChatThread old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      (old.controller ?? _own)?.removeListener(_onScroll);
      _scroll.addListener(_onScroll);
    }
    final added = _appended(old.entries, widget.entries);
    if (added.isEmpty) return;
    final incoming = added.where((e) => !_isMine(e)).toList();
    if (incoming.isNotEmpty) {
      final last = incoming.last;
      final lang = context.cbLang;
      cbAnnounce(context, '${last.author ?? last.role.label(lang)}: ${last.text}');
    }
    if (_following) {
      // Offset 0 is the bottom of the reversed list, so the newest message shows on its own;
      // settle any small slack back to it.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _scroll.hasClients && _scroll.offset != 0) _scroll.jumpTo(0);
      });
    } else if (incoming.isNotEmpty) {
      _unseen = true;
    }
  }

  // Entries at the end of [now] that were not in [before], matched by id.
  List<CbChatEntry> _appended(List<CbChatEntry> before, List<CbChatEntry> now) {
    if (identical(before, now) || now.isEmpty) return const [];
    final known = {for (final e in before) e.id};
    final added = <CbChatEntry>[];
    for (var i = now.length - 1; i >= 0 && !known.contains(now[i].id); i--) {
      added.insert(0, now[i]);
    }
    return added.length == now.length && before.isEmpty ? const [] : added;
  }

  bool _isMine(CbChatEntry e) => switch (widget.perspective) {
        CbChatPerspective.guest => e.role == CbChatRole.guest,
        CbChatPerspective.staff => e.role != CbChatRole.guest,
      };

  void _onScroll() {
    if (_unseen && _following) setState(() => _unseen = false);
  }

  void _jumpToLatest() {
    setState(() => _unseen = false);
    if (!_scroll.hasClients) return;
    final duration = context.cbDuration(CbDuration.moderate);
    if (duration == Duration.zero) {
      _scroll.jumpTo(0);
    } else {
      _scroll.animateTo(0, duration: duration, curve: CbEasing.standard);
    }
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (!_scroll.hasClients || (event is! KeyDownEvent && event is! KeyRepeatEvent)) return KeyEventResult.ignored;
    final position = _scroll.position;
    final page = position.viewportDimension * _pageShare;
    // The list is reversed: larger offsets are older messages.
    final double? target = switch (event.logicalKey) {
      LogicalKeyboardKey.pageUp => position.pixels + page,
      LogicalKeyboardKey.pageDown => position.pixels - page,
      LogicalKeyboardKey.home => position.maxScrollExtent,
      LogicalKeyboardKey.end => 0,
      _ => null,
    };
    if (target == null) return KeyEventResult.ignored;
    _scroll.jumpTo(target.clamp(position.minScrollExtent, position.maxScrollExtent));
    return KeyEventResult.handled;
  }

  @override
  void dispose() {
    (widget.controller ?? _own)?.removeListener(_onScroll);
    _own?.dispose();
    _focus.dispose();
    super.dispose();
  }

  List<Widget> _items(BuildContext context) {
    final lang = context.cbLang;
    final today = CbDate.fromDateTime(widget.now ?? DateTime.now());
    final items = <Widget>[?widget.greeting];
    CbChatEntry? previous;
    for (final e in widget.entries) {
      final day = CbDate.fromDateTime(e.time);
      final newDay = previous == null || CbDate.fromDateTime(previous.time) != day;
      if (newDay) items.add(CbChatDayDivider(key: ValueKey('day-${day.iso}'), label: CbFormat.dayLabel(lang, day, today: today)));
      final followUp = !newDay &&
          previous.role == e.role &&
          previous.author == e.author &&
          e.time.difference(previous.time) <= _groupGap;
      items.add(CbChatBubble(
        key: ValueKey(e.id),
        text: e.text,
        role: e.role,
        perspective: widget.perspective,
        author: e.author,
        time: e.time,
        delivery: e.delivery,
        viaWhatsApp: e.viaWhatsApp,
        attachment: e.attachment,
        showAuthor: !followUp,
        showAvatar: !followUp,
        onRetry: widget.onRetry == null || e.delivery != CbChatDelivery.failed ? null : () => widget.onRetry!(e),
        linkPattern: widget.linkPattern,
        linkLabel: widget.linkLabel,
        onOpenLink: widget.onOpenLink,
      ));
      previous = e;
    }
    if (widget.typing) {
      items.add(Padding(
        key: const ValueKey('typing'),
        padding: EdgeInsetsDirectional.only(start: CbAvatarSize.small.diameter + CbSpace.s200, bottom: CbSpace.s200),
        child: Align(alignment: AlignmentDirectional.centerStart, child: CbTypingIndicator(semanticLabel: widget.typingLabel)),
      ));
    }
    return items;
  }

  @override
  Widget build(BuildContext context) {
    final items = _items(context);
    final lang = context.cbLang;
    return Semantics(
      container: true,
      label: _copyConversation.resolve(lang),
      child: Focus(
        focusNode: _focus,
        onKeyEvent: _onKey,
        onFocusChange: (f) => setState(() => _focused = f),
        child: CbFocusRing(
          visible: _focused,
          borderRadius: BorderRadius.circular(CbRadius.r200),
          child: Stack(children: [
            // Reversed, so offset 0 is the newest message and new messages appear without a jump.
            ListView.builder(
              controller: _scroll,
              reverse: true,
              padding: widget.padding,
              itemCount: items.length,
              itemBuilder: (context, i) => items[items.length - 1 - i],
            ),
            if (_unseen)
              PositionedDirectional(
                start: 0,
                end: 0,
                bottom: CbSpace.s300,
                child: Center(
                  child: CbButton(
                    label: _copyNewMessages.resolve(lang),
                    onPressed: _jumpToLatest,
                    size: CbButtonSize.small,
                    trailingIcon: Icons.arrow_downward_rounded,
                  ),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}
