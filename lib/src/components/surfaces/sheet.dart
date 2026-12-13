import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../foundation/interaction.dart';
import '../../foundation/locale.dart';
import '../../foundation/theme.dart';
import '../../foundation/tokens.dart';
import '../feedback/progress.dart';
import 'dismiss_button.dart';
import 'modal.dart';

/// Where a sheet shown with [showCbSheet] attaches.
enum CbSheetPlacement {
  /// Bottom sheet on compact windows (below `breakpoint-medium`), side sheet from the end edge on
  /// wider ones.
  auto,

  /// Always a bottom sheet (centered and capped in width on wide windows).
  bottom,

  /// Always a full-height side sheet from the end edge: compare tray, admin detail.
  end,
}

/// The resting heights of a snapping [CbSheet].
enum CbSheetSnap {
  /// A strip that shows the header and a hint of content over the map.
  peek,

  /// About half the screen: the list and the map share it.
  half,

  /// Nearly the whole screen; the map stays visible as a sliver above.
  full,
}

/// Resting heights of an inline, snapping [CbSheet] (the browse list over the map).
@immutable
class CbSheetSnaps {
  /// Creates snap heights; [peek] in pixels, [half] and [full] as shares of the available height.
  const CbSheetSnaps({this.peek, this.half = 0.5, this.full = 0.92});

  /// Peek height in pixels (header plus one line); null leaves out the peek stop.
  final double? peek;

  /// Half stop, share of the height the sheet can use.
  final double half;

  /// Full stop, share of the height the sheet can use.
  final double full;
}

const CbCopy _backCopy = CbCopy('Back', 'Atrás');
const CbCopy _expandCopy = CbCopy('Expand sheet', 'Expandir panel');
const CbCopy _collapseCopy = CbCopy('Collapse sheet', 'Contraer panel');

// Grabber bar size and the strip it sits in. On snapping sheets the grabber is a button whose
// hit area grows to the 44px target.
const double _grabberWidth = 36;
const double _grabberHeight = 4;
const double _grabberStrip = CbSpace.s400 + _grabberHeight;

// Side sheets are this wide unless the window is narrower.
const double _sideWidth = 400;

// A bottom sheet forced onto a wide window is centered and capped at this width.
const double _bottomMaxWidth = 640;

// A modal bottom sheet takes at most this share of the screen height.
const double _modalMaxShare = 0.92;

// Dragging a modal bottom sheet down past this share of its height, or flinging it faster than
// [_flingVelocity] pixels per second, closes it.
const double _dismissShare = 0.3;
const double _flingVelocity = 700;

// DraggableScrollableSheet rejects a zero snap duration; this is "instant" under reduced motion.
const Duration _instant = Duration(milliseconds: 1);

/// The title row of a sheet: optional back button, [title] with an optional [description],
/// optional [trailing] action and close button, and at its bottom edge either a progress bar
/// (multi-step flows) or a hairline ([divider], which the owner turns on once content scrolls
/// under it).
class CbSheetHeader extends StatelessWidget {
  /// Creates a sheet header.
  const CbSheetHeader({super.key, this.title, this.description, this.onBack, this.onClose, this.trailing, this.progress, this.divider = false});

  /// The sheet's subject, one line: "Your stay" / "Tu estancia".
  final String? title;

  /// One supporting line: "3 nights · 2 guests" / "3 noches · 2 huéspedes".
  final String? description;

  /// Shows a back button for the previous step.
  final VoidCallback? onBack;

  /// Shows a close button. Put it on every modal sheet (the drag gesture needs an alternative).
  final VoidCallback? onClose;

  /// A small action before the close button: "Clear" / "Borrar".
  final Widget? trailing;

  /// Step progress, 0 to 1; a negative value shows an indeterminate bar. Null shows none.
  final double? progress;

  /// A hairline under the header.
  final bool divider;

  @override
  Widget build(BuildContext context) {
    final c = context.cb;
    final progress = this.progress;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: CbSpace.s200, vertical: CbSpace.s100),
        child: Row(children: [
          if (onBack != null)
            CbDismissButton(onPressed: onBack!, icon: Icons.arrow_back_rounded, semanticLabel: _backCopy.of(context), color: c.contentPrimary)
          else
            const SizedBox(width: CbSpace.s200),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: CbSpace.s200, vertical: CbSpace.s200),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                if (title != null) Semantics(header: true, child: Text(title!, style: CbType.headingSmall.copyWith(color: c.contentPrimary))),
                if (description != null) Text(description!, style: CbType.paragraphSmall.copyWith(color: c.contentSecondary)),
              ]),
            ),
          ),
          ?trailing,
          if (onClose != null) CbDismissButton(onPressed: onClose!, color: c.contentPrimary),
        ]),
      ),
      if (progress != null)
        CbProgressBar(value: progress < 0 ? null : progress)
      else if (divider)
        SizedBox(height: CbStroke.hairline, child: ColoredBox(color: c.borderSubtle)),
    ]);
  }
}

/// Marks a subtree as the content of a sheet shown by [showCbSheet], so [CbSheet] knows its
/// placement.
class _SheetPlacementScope extends InheritedWidget {
  const _SheetPlacementScope({required this.placement, required this.dismissible, required super.child});

  final CbSheetPlacement placement;
  final bool dismissible;

  static _SheetPlacementScope? maybeOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<_SheetPlacementScope>();

  @override
  bool updateShouldNotify(_SheetPlacementScope old) => placement != old.placement || dismissible != old.dismissible;
}

/// A surface that slides over the page to show related content without leaving it: the homes
/// list over the map, booking steps, filters, the compare tray, a conversation's details.
///
/// Anatomy: a grabber (bottom sheets), an optional [header] ([CbSheetHeader]), the body ([child],
/// or [bodyBuilder] for a scrollable that should hand drags over to the sheet), and an optional
/// [dock] pinned under the body (bloom's `CbButtonDock`).
///
/// Three uses:
/// - Inline with [snaps]: a non-modal bottom sheet that rests at peek, half or full height over a
///   map. Dragging the header or scrolling the body moves it between stops (`duration-sheet`,
///   `easing-sheet`; instant under reduced motion), and the grabber is a button that expands and
///   collapses it, so dragging is never the only way.
/// - Inline without snaps: a static bottom panel that hugs its content.
/// - Inside [showCbSheet]: a modal bottom sheet (drag down or press close to dismiss) or a
///   full-height side sheet from the end edge.
class CbSheet extends StatefulWidget {
  /// Creates a sheet. Give either [child] or [bodyBuilder].
  const CbSheet({
    super.key,
    this.header,
    this.child,
    this.bodyBuilder,
    this.dock,
    this.snaps,
    this.initialSnap = CbSheetSnap.half,
    this.controller,
    this.grabber = true,
    this.semanticLabel,
  }) : assert((child == null) != (bodyBuilder == null), 'Give CbSheet either child or bodyBuilder.');

  /// The title row.
  final CbSheetHeader? header;

  /// The body; the sheet scrolls it when it is taller than the room.
  final Widget? child;

  /// Builds a scrollable body that uses the given controller, so scrolling at the top of the list
  /// drags the sheet (snapping sheets) and the sheet owns the scroll position.
  final Widget Function(BuildContext context, ScrollController controller)? bodyBuilder;

  /// Pinned under the body; usually a `CbButtonDock`.
  final Widget? dock;

  /// Makes an inline sheet snap between these stops.
  final CbSheetSnaps? snaps;

  /// Where a snapping sheet rests first.
  final CbSheetSnap initialSnap;

  /// Moves a snapping sheet from outside (`animateTo`, `jumpTo`, `size`).
  final DraggableScrollableController? controller;

  /// Shows the grabber on bottom sheets.
  final bool grabber;

  /// Names the sheet for screen readers; defaults to the header title.
  final String? semanticLabel;

  @override
  State<CbSheet> createState() => _CbSheetState();
}

class _CbSheetState extends State<CbSheet> with SingleTickerProviderStateMixin {
  DraggableScrollableController? _ownController;
  final ScrollController _bodyScroll = ScrollController();
  // Modal bottom sheets: how far the sheet has been dragged down, in pixels.
  late final AnimationController _drag = AnimationController(vsync: this, lowerBound: 0, upperBound: double.infinity);
  final GlobalKey _surfaceKey = GlobalKey();

  DraggableScrollableController get _controller => widget.controller ?? (_ownController ??= DraggableScrollableController());

  @override
  void dispose() {
    _ownController?.dispose();
    _bodyScroll.dispose();
    _drag.dispose();
    super.dispose();
  }

  Widget _body(ScrollController controller) {
    final builder = widget.bodyBuilder;
    if (builder != null) return builder(context, controller);
    return SingleChildScrollView(controller: controller, child: widget.child);
  }

  Widget _grabberBar(BuildContext context) {
    final c = context.cb;
    return SizedBox(
      height: _grabberStrip,
      child: Center(
        child: Container(
          width: _grabberWidth,
          height: _grabberHeight,
          decoration: BoxDecoration(color: c.borderOpaque, borderRadius: BorderRadius.circular(CbRadius.pill)),
        ),
      ),
    );
  }

  // The surface every placement shares: fill, corners, shadow, header, body, dock.
  // Sheets are raised surfaces (`background-secondary`), so their edge stays visible on dark grounds.
  Widget _surface(BuildContext context, {required Widget top, required Widget body, required BorderRadius radius, bool hug = false, bool modal = false}) {
    final c = context.cb;
    final label = widget.semanticLabel ?? widget.header?.title;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      namesRoute: modal && label != null,
      label: label,
      child: Material(
        key: _surfaceKey,
        type: MaterialType.transparency,
        child: DecoratedBox(
          decoration: BoxDecoration(color: c.backgroundSecondary, borderRadius: radius, boxShadow: context.cbShadows.s300),
          child: ClipRRect(
            borderRadius: radius,
            child: Column(mainAxisSize: hug ? MainAxisSize.min : MainAxisSize.max, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              top,
              if (hug) Flexible(child: body) else Expanded(child: body),
              ?widget.dock,
            ]),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scope = _SheetPlacementScope.maybeOf(context);
    if (scope == null) return widget.snaps == null ? _buildStatic(context) : _buildSnapping(context, widget.snaps!);
    final wide = context.cbWindow.index >= CbWindowClass.medium.index;
    final placement = switch (scope.placement) {
      CbSheetPlacement.auto => wide ? CbSheetPlacement.end : CbSheetPlacement.bottom,
      final p => p,
    };
    return placement == CbSheetPlacement.end ? _buildSide(context) : _buildModalBottom(context, dismissible: scope.dismissible);
  }

  static const _topRadius = BorderRadius.vertical(top: Radius.circular(CbRadius.r400));

  Widget _top(BuildContext context, {required bool grabber}) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (grabber && widget.grabber) ExcludeSemantics(child: _grabberBar(context)) else const SizedBox(height: CbSpace.s200),
        ?widget.header,
      ]);

  Widget _buildStatic(BuildContext context) {
    return Align(
      alignment: Alignment.bottomCenter,
      child: _surface(context, top: _top(context, grabber: false), body: _body(_bodyScroll), radius: _topRadius, hug: true),
    );
  }

  Widget _buildSide(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final radius = rtl
        ? const BorderRadius.horizontal(right: Radius.circular(CbRadius.r400))
        : const BorderRadius.horizontal(left: Radius.circular(CbRadius.r400));
    final width = math.min(_sideWidth, MediaQuery.sizeOf(context).width - CbSpace.s1200);
    return Align(
      alignment: AlignmentDirectional.centerEnd,
      child: SizedBox(
        width: width,
        height: double.infinity,
        child: SafeArea(left: false, right: false, child: _surface(context, top: _top(context, grabber: false), body: _body(_bodyScroll), radius: radius, modal: true)),
      ),
    );
  }

  void _onDragUpdate(DragUpdateDetails d) => _drag.value = math.max(0, _drag.value + d.delta.dy);

  void _onDragEnd(DragEndDetails d, bool dismissible) {
    final height = _surfaceKey.currentContext?.size?.height ?? 1;
    final fling = d.velocity.pixelsPerSecond.dy > _flingVelocity;
    if (dismissible && (fling || _drag.value > height * _dismissShare)) {
      Navigator.of(context).maybePop();
      return;
    }
    _drag.animateTo(0, duration: context.cbDuration(CbDuration.fast), curve: CbEasing.standard);
  }

  Widget _buildModalBottom(BuildContext context, {required bool dismissible}) {
    final media = MediaQuery.of(context);
    final top = GestureDetector(
      behavior: HitTestBehavior.translucent,
      onVerticalDragUpdate: _onDragUpdate,
      onVerticalDragEnd: (d) => _onDragEnd(d, dismissible),
      child: _top(context, grabber: true),
    );
    return Align(
      alignment: Alignment.bottomCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: _bottomMaxWidth, maxHeight: media.size.height * _modalMaxShare),
        child: AnimatedBuilder(
          animation: _drag,
          builder: (context, child) => Transform.translate(offset: Offset(0, _drag.value), child: child),
          child: Padding(
            padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
            child: _surface(context, top: top, body: _body(_bodyScroll), radius: _topRadius, hug: true, modal: true),
          ),
        ),
      ),
    );
  }

  Widget _buildSnapping(BuildContext context, CbSheetSnaps snaps) {
    return LayoutBuilder(builder: (context, constraints) {
      final height = constraints.maxHeight;
      final peek = snaps.peek == null ? null : (snaps.peek! / height).clamp(0.05, snaps.half);
      final stops = <double>[?peek, snaps.half, snaps.full];
      final initial = switch (widget.initialSnap) {
        CbSheetSnap.peek => peek ?? snaps.half,
        CbSheetSnap.half => snaps.half,
        CbSheetSnap.full => snaps.full,
      };
      final snapDuration = context.cbDuration(CbDuration.sheet);
      return DraggableScrollableSheet(
        controller: _controller,
        initialChildSize: initial,
        minChildSize: stops.first,
        maxChildSize: snaps.full,
        snap: true,
        snapSizes: stops.length > 2 ? stops.sublist(1, stops.length - 1) : null,
        snapAnimationDuration: snapDuration == Duration.zero ? _instant : snapDuration,
        builder: (context, scroll) {
          final top = _SnapHandle(
            controller: _controller,
            stops: stops,
            height: height,
            grabber: widget.grabber ? _grabberBar(context) : null,
            header: widget.header,
          );
          return _surface(context, top: top, body: _body(scroll), radius: _topRadius);
        },
      );
    });
  }
}

/// The draggable top of a snapping sheet: dragging it moves the sheet, releasing snaps to the
/// nearest stop (biased by the fling), and the grabber is a button that steps to the next stop.
class _SnapHandle extends StatefulWidget {
  const _SnapHandle({required this.controller, required this.stops, required this.height, required this.grabber, required this.header});

  final DraggableScrollableController controller;
  final List<double> stops;
  final double height;
  final Widget? grabber;
  final Widget? header;

  @override
  State<_SnapHandle> createState() => _SnapHandleState();
}

class _SnapHandleState extends State<_SnapHandle> {
  // Whether the sheet rests at its top stop; drives the grabber's label and expanded state.
  bool _top = false;

  double get _size => widget.controller.isAttached ? widget.controller.size : widget.stops.first;

  bool get _atTop => _size >= widget.stops.last - 0.01;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onSize);
    // The controller attaches during the first layout; read the starting stop (initialSnap: full)
    // right after it, so the grabber never announces "Expand" on an open sheet.
    WidgetsBinding.instance.addPostFrameCallback((_) => _onSize());
  }

  @override
  void didUpdateWidget(_SnapHandle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onSize);
      widget.controller.addListener(_onSize);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onSize);
    super.dispose();
  }

  // Follows every size change (drags, flings, scroll hand-off, the owner's controller calls).
  void _onSize() {
    final top = _atTop;
    if (top != _top && mounted) setState(() => _top = top);
  }

  void _animateTo(double size) {
    if (!widget.controller.isAttached) return;
    final duration = context.cbDuration(CbDuration.sheet);
    if (duration == Duration.zero) {
      widget.controller.jumpTo(size);
    } else {
      widget.controller.animateTo(size, duration: duration, curve: CbEasing.sheet);
    }
  }

  void _onDragUpdate(DragUpdateDetails d) {
    if (!widget.controller.isAttached) return;
    final next = (_size - d.delta.dy / widget.height).clamp(widget.stops.first, widget.stops.last);
    widget.controller.jumpTo(next);
  }

  void _onDragEnd(DragEndDetails d) {
    final v = d.velocity.pixelsPerSecond.dy;
    final size = _size;
    double target;
    if (v.abs() > _flingVelocity) {
      // A fling goes one stop in its direction.
      target = v < 0
          ? widget.stops.firstWhere((s) => s > size + 0.01, orElse: () => widget.stops.last)
          : widget.stops.lastWhere((s) => s < size - 0.01, orElse: () => widget.stops.first);
    } else {
      target = widget.stops.reduce((a, b) => (a - size).abs() <= (b - size).abs() ? a : b);
    }
    _animateTo(target);
  }

  // The grabber button: up one stop, or back to the lowest from the top.
  void _step() {
    final size = _size;
    _animateTo(_top ? widget.stops.first : widget.stops.firstWhere((s) => s > size + 0.01, orElse: () => widget.stops.last));
  }

  @override
  Widget build(BuildContext context) {
    final grabber = widget.grabber;
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onVerticalDragUpdate: _onDragUpdate,
      onVerticalDragEnd: _onDragEnd,
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (grabber != null)
          CbPressable(
            onPressed: _step,
            semanticLabel: (_top ? _collapseCopy : _expandCopy).of(context),
            expanded: _top,
            excludeSemantics: true,
            borderRadius: BorderRadius.circular(CbRadius.pill),
            minSize: const Size(CbSize.touchTarget * 2, CbSize.touchTarget),
            builder: (context, s) => SizedBox(width: CbSize.touchTarget * 2, child: grabber),
          )
        else
          const SizedBox(height: CbSpace.s200),
        ?widget.header,
      ]),
    );
  }
}

/// Shows a modal sheet. [builder] usually returns a [CbSheet] with a header that has a close
/// button. With [CbSheetPlacement.auto] it is a bottom sheet on compact windows (rises over
/// `duration-sheet`) and a side sheet from the end edge on wider ones. Completes with the value
/// the sheet pops.
///
/// ```dart
/// showCbSheet<void>(
///   context,
///   builder: (context) => CbSheet(
///     header: CbSheetHeader(title: 'Filters', onClose: () => Navigator.pop(context)),
///     child: const FiltersForm(),
///   ),
/// );
/// ```
Future<T?> showCbSheet<T>(BuildContext context, {required WidgetBuilder builder, CbSheetPlacement placement = CbSheetPlacement.auto, bool dismissible = true, String? semanticLabel}) {
  final wide = context.cbWindow.index >= CbWindowClass.medium.index;
  final side = placement == CbSheetPlacement.end || (placement == CbSheetPlacement.auto && wide);
  return showCbModal<T>(
    context,
    dismissible: dismissible,
    motion: side ? CbModalMotion.slideEnd : CbModalMotion.rise,
    semanticLabel: semanticLabel,
    builder: (context) => _SheetPlacementScope(placement: side ? CbSheetPlacement.end : CbSheetPlacement.bottom, dismissible: dismissible, child: Builder(builder: builder)),
  );
}
