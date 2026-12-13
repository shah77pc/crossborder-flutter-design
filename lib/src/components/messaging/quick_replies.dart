import 'package:flutter/material.dart';

import '../../foundation/locale.dart';
import '../../foundation/tokens.dart';
import '../action/chip.dart';

const _copySuggested = CbCopy('Suggested replies', 'Respuestas sugeridas');

/// Ready-made replies the guest can send with one tap: "Is it available this weekend?" /
/// "¿Está disponible este fin de semana?". Each reply is an action chip; choosing one sends it as
/// typed text through [onSelected]. [scroll] keeps them on one sideways-scrolling line above the
/// composer; otherwise they wrap.
class CbQuickReplies extends StatelessWidget {
  /// Creates the replies; [onSelected] null shows them disabled.
  const CbQuickReplies({super.key, required this.replies, required this.onSelected, this.scroll = false, this.semanticLabel});

  /// The replies, in the active language, short enough to read at a glance.
  final List<String> replies;

  /// Called with the chosen reply.
  final ValueChanged<String>? onSelected;

  /// One sideways-scrolling line instead of wrapping lines.
  final bool scroll;

  /// Names the group; defaults to "Suggested replies" / "Respuestas sugeridas".
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    if (replies.isEmpty) return const SizedBox.shrink();
    final onSelected = this.onSelected;
    final chips = [
      for (final reply in replies)
        CbChip.action(
          label: reply,
          icon: Icons.chat_bubble_outline_rounded,
          onPressed: onSelected == null ? null : () => onSelected(reply),
        ),
    ];
    final Widget body = scroll
        ? SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              for (var i = 0; i < chips.length; i++) ...[if (i > 0) const SizedBox(width: CbSpace.s200), chips[i]],
            ]),
          )
        : Wrap(spacing: CbSpace.s200, runSpacing: CbSpace.s200, children: chips);
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: semanticLabel ?? _copySuggested.of(context),
      child: body,
    );
  }
}
