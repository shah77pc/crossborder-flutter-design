import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/theme.dart';
import '../../foundation/tokens.dart';
import 'dismiss_button.dart';

/// Where a [CbPopover] opens relative to its anchor. It flips to the other side when the
/// preferred side has too little room.
enum CbPopoverPlacement {
  /// Under the anchor (menus, field suggestions).
  below,

  /// Over the anchor (controls near the bottom edge, map pins).
  above,
}

/// Opens and closes a [CbPopover]. Owners call [open], [close] or [toggle] from their trigger;
/// the popover closes itself on Escape and on a tap outside, and reports it through
/// [CbPopover.onClosed].
class CbPopoverController extends ChangeNotifier {
  bool _open = false;

  /// Whether the popover is showing (or about to).
  bool get isOpen => _open;

  /// Shows the popover.
  void open() {
    if (_open) return;
    _open = true;
    notifyListeners();
  }

  /// Hides the popover.
  void close() {
    if (!_open) return;
    _open = false;
    notifyListeners();
  }

  /// Shows the popover when hidden, hides it when shown.
  void toggle() => _open ? close() : open();
}

// Room the popover keeps from the screen edges.
const double _edge = CbSpace.s400;

// Gap between the anchor and the panel.
const double _gap = CbSpace.s200;

// How far the panel travels while it fades in.
const double _rise = CbSpace.s100;

// Default panel limits: wide enough for a short paragraph, tall enough for about eight rows.
const double _defaultMaxWidth = 320;
const double _defaultMaxHeight = 360;

/// An anchored panel on a raised surface that floats next to [child]: field menus and
/// suggestions, info popovers ("What is SENTRI?" / "¿Qué es SENTRI?"), small option lists.
///
/// It opens on the [placement] side, flips when that side lacks room, lines up with the anchor's
/// start edge and stays [_edge] clear of the screen. It fades in over `duration-fast` with
/// `easing-enter` (instant under reduced motion). Escape and a tap outside close it. With
/// [takeFocus] it moves keyboard focus into the panel on open and back to what had it on close;
/// with `takeFocus: false` (comboboxes) focus stays in the anchor's field and the owner drives the
/// options with the arrow keys.
///
/// The anchor owns its own semantics: set `expanded: controller.isOpen` on the trigger (a
/// `CbPressable`, a select field) so screen readers hear whether the panel is open.
class CbPopover extends StatefulWidget {
  /// Creates a popover anchored to [child].
  const CbPopover({
    super.key,
    required this.child,
    required this.contentBuilder,
    required this.controller,
    this.placement = CbPopoverPlacement.below,
    this.matchAnchorWidth = false,
    this.takeFocus = true,
    this.padding = const EdgeInsets.all(CbSpace.s400),
    this.maxWidth = _defaultMaxWidth,
    this.maxHeight = _defaultMaxHeight,
    this.semanticLabel,
    this.onClosed,
  });

  /// The anchor: a button, a field, a pin.
  final Widget child;

  /// Builds the panel content. It sits inside the surface, under [padding].
  final WidgetBuilder contentBuilder;

  /// Opens and closes the panel.
  final CbPopoverController controller;

  /// Preferred side; flips when it has too little room.
  final CbPopoverPlacement placement;

  /// Makes the panel exactly as wide as the anchor (select menus, suggestions).
  final bool matchAnchorWidth;

  /// Moves focus into the panel on open and back on close. False for comboboxes.
  final bool takeFocus;

  /// Space between the surface edge and the content; [EdgeInsets.zero] for edge-to-edge lists.
  final EdgeInsetsGeometry padding;

  /// Widest the panel grows unless [matchAnchorWidth] is set.
  final double maxWidth;

  /// Tallest the panel grows. Content that can be taller scrolls itself (menus pass a `ListView`).
  final double maxHeight;

  /// Names the panel for screen readers ("Sort options" / "Opciones de orden").
  final String? semanticLabel;

  /// Called after the panel closes itself (Escape, outside tap).
  final VoidCallback? onClosed;

  @override
  State<CbPopover> createState() => _CbPopoverState();
}

class _CbPopoverState extends State<CbPopover> with SingleTickerProviderStateMixin {
  final _portal = OverlayPortalController();
  final _link = LayerLink();
  final _anchorKey = GlobalKey();
  final _panelFocus = FocusScopeNode(debugLabel: 'CbPopover');
  final _tapGroup = Object();
  late final AnimationController _motion = AnimationController(vsync: this)
    ..addStatusListener((status) {
      if (status == AnimationStatus.dismissed && _portal.isShowing && !widget.controller.isOpen) setState(_portal.hide);
    });
  FocusNode? _returnFocus;
  bool _above = false;
  double _anchorWidth = 0;
  // Horizontal shift that keeps the panel [_edge] clear of the screen sides.
  double _shift = 0;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_sync);
    if (widget.controller.isOpen) WidgetsBinding.instance.addPostFrameCallback((_) => _sync());
  }

  @override
  void didUpdateWidget(CbPopover oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_sync);
      widget.controller.addListener(_sync);
      _sync();
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_sync);
    _motion.dispose();
    _panelFocus.dispose();
    super.dispose();
  }

  // Follows the controller: measures the anchor and shows on open, plays the exit on close.
  void _sync() {
    if (!mounted) return;
    final open = widget.controller.isOpen;
    if (open && (!_portal.isShowing || _motion.status == AnimationStatus.reverse)) {
      _measure();
      if (widget.takeFocus) _returnFocus = FocusManager.instance.primaryFocus;
      setState(_portal.show);
      _motion.duration = context.cbDuration(CbDuration.fast);
      _motion.forward();
      if (widget.takeFocus) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && widget.controller.isOpen) _panelFocus.requestFocus();
        });
      }
    } else if (!open && _portal.isShowing) {
      _motion.reverseDuration = context.cbDuration(CbDuration.fast);
      _motion.reverse();
      if (widget.takeFocus) {
        final back = _returnFocus;
        _returnFocus = null;
        // Return focus only if it was still in the panel (or lost): a tap outside that focused
        // another control keeps that control focused.
        final current = FocusManager.instance.primaryFocus;
        final inPanel = current == null || current == _panelFocus || _panelFocus.hasFocus;
        if (inPanel && back != null && back.context != null && back.canRequestFocus) back.requestFocus();
      }
    }
  }

  // Picks the side with room and records the anchor width for [CbPopover.matchAnchorWidth].
  void _measure() {
    final box = _anchorKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    final screen = MediaQuery.sizeOf(context);
    final top = box.localToGlobal(Offset.zero).dy;
    final roomBelow = screen.height - top - box.size.height - _edge;
    final roomAbove = top - _edge;
    final need = widget.maxHeight.clamp(0.0, screen.height / 2);
    _above = widget.placement == CbPopoverPlacement.above ? !(roomAbove < need && roomBelow > roomAbove) : (roomBelow < need && roomAbove > roomBelow);
    _anchorWidth = box.size.width;
    // Keep the panel's expected width on screen: shift it toward the start when it would run past
    // the end edge, never past the start edge.
    final left = box.localToGlobal(Offset.zero).dx;
    final width = (widget.matchAnchorWidth ? _anchorWidth : widget.maxWidth).clamp(0.0, screen.width - 2 * _edge);
    final overflow = left + width - (screen.width - _edge);
    _shift = overflow > 0 ? -overflow : 0;
    if (left + _shift < _edge) _shift = _edge - left;
  }

  void _dismiss() {
    if (!widget.controller.isOpen) return;
    widget.controller.close();
    widget.onClosed?.call();
  }

  @override
  Widget build(BuildContext context) {
    return TapRegion(
      groupId: _tapGroup,
      onTapOutside: (_) => _dismiss(),
      child: CallbackShortcuts(
        // Escape from the anchor's own focus (combobox fields keep focus there).
        bindings: {if (widget.controller.isOpen) const SingleActivator(LogicalKeyboardKey.escape): _dismiss},
        child: CompositedTransformTarget(
          link: _link,
          child: OverlayPortal(
            controller: _portal,
            overlayChildBuilder: _buildPanel,
            child: KeyedSubtree(key: _anchorKey, child: widget.child),
          ),
        ),
      ),
    );
  }

  Widget _buildPanel(BuildContext context) {
    final c = context.cb;
    final screen = MediaQuery.sizeOf(context);
    final width = widget.matchAnchorWidth ? _anchorWidth : null;
    final maxWidth = (width ?? widget.maxWidth).clamp(0.0, screen.width - 2 * _edge);
    Widget panel = ConstrainedBox(
      constraints: BoxConstraints(minWidth: width ?? 0, maxWidth: maxWidth, maxHeight: widget.maxHeight),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.backgroundSecondary,
          borderRadius: BorderRadius.circular(CbRadius.r300),
          border: Border.all(color: c.borderSubtle, width: CbStroke.hairline),
          boxShadow: context.cbShadows.s200,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(CbRadius.r300),
          child: Material(
            type: MaterialType.transparency,
            child: Padding(padding: widget.padding, child: Builder(builder: widget.contentBuilder)),
          ),
        ),
      ),
    );
    panel = Semantics(container: true, explicitChildNodes: true, label: widget.semanticLabel, child: panel);
    if (widget.takeFocus) {
      // The shortcut sits above the scope, so Escape works even when the scope itself holds focus
      // (a panel with nothing focusable inside).
      panel = CallbackShortcuts(
        bindings: {const SingleActivator(LogicalKeyboardKey.escape): _dismiss},
        child: FocusScope(node: _panelFocus, child: panel),
      );
    }
    final above = _above;
    return Positioned(
      left: 0,
      top: 0,
      child: CompositedTransformFollower(
        link: _link,
        showWhenUnlinked: false,
        targetAnchor: above ? Alignment.topLeft : Alignment.bottomLeft,
        followerAnchor: above ? Alignment.bottomLeft : Alignment.topLeft,
        offset: Offset(_shift, above ? -_gap : _gap),
        child: TapRegion(
          groupId: _tapGroup,
          child: AnimatedBuilder(
            animation: _motion,
            builder: (context, child) {
              final t = CbEasing.enter.transform(_motion.value);
              return Opacity(opacity: t, child: Transform.translate(offset: Offset(0, (above ? _rise : -_rise) * (1 - t)), child: child));
            },
            child: panel,
          ),
        ),
      ),
    );
  }
}

/// The standard content of an info popover: a title, a short body and up to two actions, with an
/// optional close button. Put it in [CbPopover.contentBuilder] with `padding: EdgeInsets.zero`.
class CbPopoverCard extends StatelessWidget {
  /// Creates the card content.
  const CbPopoverCard({super.key, required this.title, required this.body, this.actions = const [], this.onClose});

  /// A few words in `heading-small`: "Ready Lane".
  final String title;

  /// One or two sentences in `paragraph-small`.
  final String body;

  /// Usually one or two small `CbButton`s.
  final List<Widget> actions;

  /// Shows the close button in the title row.
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final c = context.cb;
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(CbSpace.s400, onClose == null ? CbSpace.s400 : CbSpace.s0, onClose == null ? CbSpace.s400 : CbSpace.s0, CbSpace.s400),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          Expanded(child: Semantics(header: true, child: Text(title, style: CbType.headingSmall.copyWith(color: c.contentPrimary)))),
          if (onClose != null) CbDismissButton(onPressed: onClose!),
        ]),
        SizedBox(height: onClose == null ? CbSpace.s100 : CbSpace.s0),
        Padding(
          padding: EdgeInsetsDirectional.only(end: onClose == null ? 0 : CbSpace.s400),
          child: Text(body, style: CbType.paragraphSmall.copyWith(color: c.contentSecondary)),
        ),
        if (actions.isNotEmpty) ...[
          const SizedBox(height: CbSpace.s300),
          Wrap(spacing: CbSpace.s200, runSpacing: CbSpace.s200, children: actions),
        ],
      ]),
    );
  }
}
