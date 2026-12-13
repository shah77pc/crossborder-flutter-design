import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/theme.dart';
import '../../foundation/tokens.dart';

// A pointer must rest this long before the tooltip shows, so passing over controls stays quiet.
const Duration _wait = Duration(milliseconds: 500);

// Distance from the control's center to the tooltip.
const double _offset = CbSpace.s600 + CbSpace.s100;

/// A short inverse label that names an icon-only control: "Recenter map" / "Centrar mapa",
/// "Copy address" / "Copiar dirección".
///
/// It shows on hover (after a short rest), on long press, and when the control gets keyboard
/// focus; Escape hides it. It fades over `duration-fast`. It never carries information the
/// control's own label lacks, so screen readers skip it by default ([excludeFromSemantics]).
class CbTooltip extends StatefulWidget {
  /// Wraps [child] with a tooltip.
  const CbTooltip({super.key, required this.message, required this.child, this.preferBelow = true, this.excludeFromSemantics = true});

  /// Two to four words in sentence case.
  final String message;

  /// The control it names, usually an icon button.
  final Widget child;

  /// Shows below the control when there is room, else above.
  final bool preferBelow;

  /// Leaves the message out of the semantics tree (the control's label already says it).
  final bool excludeFromSemantics;

  @override
  State<CbTooltip> createState() => _CbTooltipState();
}

class _CbTooltipState extends State<CbTooltip> {
  final _tooltip = GlobalKey<TooltipState>();

  // Keyboard users get the same name pointer users see when focus lands on the control.
  void _onFocus(bool focused) {
    if (focused && FocusManager.instance.highlightMode == FocusHighlightMode.traditional) {
      _tooltip.currentState?.ensureTooltipVisible();
    } else if (!focused) {
      Tooltip.dismissAllToolTips();
    }
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.escape && Tooltip.dismissAllToolTips()) return KeyEventResult.handled;
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.cb;
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onFocusChange: _onFocus,
      onKeyEvent: _onKey,
      child: Tooltip(
        key: _tooltip,
        message: widget.message,
        preferBelow: widget.preferBelow,
        excludeFromSemantics: widget.excludeFromSemantics,
        waitDuration: context.cbReduceMotion ? Duration.zero : _wait,
        showDuration: CbDuration.toastHold,
        exitDuration: context.cbDuration(CbDuration.fast),
        padding: const EdgeInsets.symmetric(horizontal: CbSpace.s300, vertical: CbSpace.s200),
        verticalOffset: _offset,
        decoration: BoxDecoration(color: c.backgroundInverse, borderRadius: BorderRadius.circular(CbRadius.r200)),
        textStyle: CbType.paragraphXsmall.copyWith(color: c.contentInverse),
        child: widget.child,
      ),
    );
  }
}
