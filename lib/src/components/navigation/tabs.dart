import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/interaction.dart';
import '../../foundation/locale.dart';
import '../../foundation/theme.dart';
import '../../foundation/tokens.dart';
import '../feedback/badge.dart';
import '../surfaces/tooltip.dart';

const CbCopy _unavailableCopy = CbCopy('unavailable', 'no disponible');
const CbCopy _ofCopy = CbCopy('of', 'de');

// Room around a scrolling row so the focus ring (2px, offset 2px) is not clipped.
const double _ringRoom = CbStroke.focusRing + CbStroke.focusOffset;

// Where a focused tab lands when a scrolling row brings it into view: the middle.
const double _revealAlignment = 0.5;

// Height of a tab (`control-medium`, the indicator drawn inside it) and of the indicator.
const double _tabHeight = CbSize.controlMedium;
const double _indicator = CbStroke.thick;

/// One tab of [CbTabs].
@immutable
class CbTab {
  /// Creates a tab.
  const CbTab({required this.label, this.icon, this.badgeCount, this.unavailable, this.semanticLabel});

  /// One or two words: "Inbox" / "Bandeja", "Payments" / "Pagos".
  final String label;

  /// Optional 20px glyph before the label.
  final IconData? icon;

  /// A count after the label (unread, pending); zero or null shows none.
  final int? badgeCount;

  /// Why the tab cannot be opened right now ("Coming soon" / "Próximamente"). Non-null keeps the
  /// tab in the row, dimmed: it cannot be selected (pressing it does nothing), the arrow keys can
  /// still move focus onto it so keyboard users meet the reason, which shows as a tooltip on hover,
  /// long press and focus, and it reads "Payments, unavailable" with the reason as hint.
  final String? unavailable;

  /// Spoken label when it should say more than [label] and the bare count: "Inbox, 4 unread" /
  /// "Bandeja, 4 sin leer". The position ("1 of 5") is added after it.
  final String? semanticLabel;
}

/// Switches between views of the same page: the admin console's Inbox, WhatsApp, Payments,
/// Listings and Calendar; a home's Overview, Reviews and Location.
///
/// The selected tab has a SemiBold `content-primary` label over a 2px `accent` indicator; the
/// others are `content-secondary`, `content-primary` on hover. The indicator fades between tabs
/// over `duration-fast`. One Tab stop: Left and Right move between tabs and select them (they
/// mirror in right-to-left), Home and End jump to the ends; an unavailable tab takes focus but
/// not the selection. [scrollable] lets many or long (Spanish) labels scroll sideways; the focused
/// tab scrolls into view. Each tab is announced with its position ("Inbox, 1 of 5") and as
/// selected when it is.
class CbTabs extends StatefulWidget {
  /// Creates the tab row.
  const CbTabs({super.key, required this.tabs, required this.index, required this.onChanged, this.scrollable = false});

  /// The tabs, two to six.
  final List<CbTab> tabs;

  /// The selected tab.
  final int index;

  /// Called with the tab to select; null disables the row.
  final ValueChanged<int>? onChanged;

  /// Scrolls sideways instead of sharing the width equally.
  final bool scrollable;

  @override
  State<CbTabs> createState() => _CbTabsState();
}

class _CbTabsState extends State<CbTabs> with CbRovingFocus<CbTabs> {
  @override
  void initState() {
    super.initState();
    // A scrolling row shows its selected tab on first build, without animation.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !widget.scrollable || focusNodes.isEmpty) return;
      final target = focusNodes[widget.index].context?.findRenderObject();
      final row = focusNodes[widget.index].context == null ? null : Scrollable.maybeOf(focusNodes[widget.index].context!);
      if (target != null && row != null) row.position.ensureVisible(target, alignment: _revealAlignment);
    });
  }

  void _select(int i) {
    widget.onChanged?.call(i);
    focusNodes[i].requestFocus();
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return KeyEventResult.ignored;
    if (widget.onChanged == null) return KeyEventResult.ignored;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final current = focusNodes.indexWhere((n) => n.hasFocus);
    final from = current < 0 ? widget.index : current;
    final n = widget.tabs.length;
    final key = event.logicalKey;
    int? next;
    if (key == LogicalKeyboardKey.arrowRight) next = from + (rtl ? -1 : 1);
    if (key == LogicalKeyboardKey.arrowLeft) next = from + (rtl ? 1 : -1);
    if (key == LogicalKeyboardKey.home) next = 0;
    if (key == LogicalKeyboardKey.end) next = n - 1;
    if (next == null) return KeyEventResult.ignored;
    final target = (next % n + n) % n;
    // An unavailable tab takes focus (its reason shows) but never the selection.
    if (widget.tabs[target].unavailable != null) {
      focusNodes[target].requestFocus();
    } else if (target != widget.index) {
      _select(target);
    } else {
      focusNodes[target].requestFocus();
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    assert(widget.index >= 0 && widget.index < widget.tabs.length, 'CbTabs.index must point at one of the tabs.');
    syncFocusNodes(widget.tabs.length);
    // The Tab stop is the selected tab, or the first openable one if the selection is unavailable.
    final openable = widget.tabs.indexWhere((t) => t.unavailable == null);
    syncTabStop(widget.tabs[widget.index].unavailable == null || openable < 0 ? widget.index : openable);
    final c = context.cb;
    final tabs = [
      for (var i = 0; i < widget.tabs.length; i++)
        _TabButton(
          tab: widget.tabs[i],
          selected: i == widget.index,
          focusNode: focusNodes[i],
          expand: !widget.scrollable,
          scrollable: widget.scrollable,
          position: i + 1,
          count: widget.tabs.length,
          // Unavailable tabs stay focusable (a press does nothing) so keyboard users reach the reason.
          onPressed: widget.onChanged == null ? null : (widget.tabs[i].unavailable != null ? () {} : () => _select(i)),
        ),
    ];
    final Widget row = widget.scrollable
        // Clipped at the sides only, so a focused tab's ring shows above and below the row.
        ? ClipRect(
            clipper: const _SidesClipper(),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              padding: const EdgeInsets.symmetric(horizontal: _ringRoom),
              child: Row(children: tabs),
            ),
          )
        : Row(children: [for (final t in tabs) Expanded(child: t)]);
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: _onKey,
      child: DecoratedBox(
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.borderSubtle, width: CbStroke.hairline))),
        child: Semantics(container: true, explicitChildNodes: true, child: row),
      ),
    );
  }
}

/// Clips the scrolling row at its sides and leaves `_ringRoom` above and below it.
class _SidesClipper extends CustomClipper<Rect> {
  const _SidesClipper();

  @override
  Rect getClip(Size size) => Rect.fromLTRB(0, -_ringRoom, size.width, size.height + _ringRoom);

  @override
  bool shouldReclip(_SidesClipper oldClipper) => false;
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.tab,
    required this.selected,
    required this.focusNode,
    required this.expand,
    required this.scrollable,
    required this.position,
    required this.count,
    required this.onPressed,
  });

  final CbTab tab;
  final bool scrollable;
  final int position;
  final int count;
  final bool selected;
  final FocusNode focusNode;
  final bool expand;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.cb;
    final badge = tab.badgeCount ?? 0;
    final reason = tab.unavailable;
    final label = [
      tab.semanticLabel ?? [tab.label, if (badge > 0) '$badge'].join(', '),
      if (reason != null) _unavailableCopy.of(context),
      '$position ${_ofCopy.of(context)} $count',
    ].join(', ');
    final button = CbPressable(
      onPressed: onPressed,
      focusNode: focusNode,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      semanticLabel: label,
      hint: reason,
      excludeSemantics: true,
      centered: !expand,
      borderRadius: BorderRadius.circular(CbRadius.r100),
      onFocusChanged: (focused) {
        // Only the row's own scroll moves, so a tab row inside a scrolling page never jumps the page.
        if (!focused || !scrollable) return;
        final target = context.findRenderObject();
        final row = Scrollable.maybeOf(context);
        if (target == null || row == null) return;
        row.position.ensureVisible(target, alignment: _revealAlignment, duration: context.cbDuration(CbDuration.fast), curve: CbEasing.standard);
      },
      builder: (context, s) {
        final color = !s.enabled || reason != null ? c.contentDisabled : (selected || s.active ? c.contentPrimary : c.contentSecondary);
        final duration = context.cbDuration(CbDuration.fast);
        return SizedBox(
          height: _tabHeight,
          child: Stack(children: [
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: CbSpace.s400),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  if (tab.icon != null) ...[Icon(tab.icon, size: CbSize.iconMedium, color: color), const SizedBox(width: CbSpace.s200)],
                  Flexible(
                    child: Text(
                      tab.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: CbType.labelLarge.copyWith(color: color, fontWeight: selected ? FontWeight.w600 : FontWeight.w500),
                    ),
                  ),
                  if (badge > 0) ...[const SizedBox(width: CbSpace.s200), CbBadge.count(badge, tone: CbTone.accent)],
                ]),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: AnimatedOpacity(
                opacity: selected ? 1 : 0,
                duration: duration,
                curve: CbEasing.standard,
                child: SizedBox(height: _indicator, child: ColoredBox(color: s.enabled ? c.accent : c.contentDisabled)),
              ),
            ),
          ]),
        );
      },
    );
    return reason == null ? button : CbTooltip(message: reason, child: button);
  }
}
