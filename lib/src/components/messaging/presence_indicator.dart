import 'package:flutter/material.dart';

import '../../foundation/theme.dart';
import '../../foundation/tokens.dart';
import '../listing/avatar.dart';

// The dot beside the text: larger than an avatar's so it reads at text size.
const double _dotSize = 10;

/// A presence dot and a sentence: "Team online · usually replies in minutes", or in the staff
/// inbox "Live · waiting for visitors". The dot's shape differs per state (solid, ring with dot,
/// hollow ring) so it never relies on color alone, and the sentence is announced politely when it
/// changes ([live]).
class CbPresenceIndicator extends StatelessWidget {
  /// Creates the indicator.
  const CbPresenceIndicator({super.key, required this.presence, required this.label, this.live = true});

  /// The state shown by the dot.
  final CbPresence presence;

  /// The sentence; say what the state means for the reader.
  final String label;

  /// Announces changes to [label] politely.
  final bool live;

  @override
  Widget build(BuildContext context) {
    final c = context.cb;
    return Semantics(
      container: true,
      liveRegion: live,
      label: label,
      excludeSemantics: true,
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        CbPresenceDot(presence, size: _dotSize),
        const SizedBox(width: CbSpace.s200),
        Flexible(child: Text(label, style: CbType.labelSmall.copyWith(color: c.contentPrimary))),
      ]),
    );
  }
}
