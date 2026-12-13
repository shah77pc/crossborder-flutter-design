import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../foundation/color_math.dart';
import '../../foundation/interaction.dart';
import '../../foundation/locale.dart';
import '../../foundation/theme.dart';
import '../../foundation/tokens.dart';

// The brass hairline of a resting primary button, as a share of full brass; hover and focus show
// it in full.
const double _edgeRest = 0.55;

// Icons on a primary (ink) button are brass, darkened or lightened until they reach the 3:1
// non-text contrast floor against the ink.
const double _iconContrast = 3;

// How far hover moves a destructive fill toward content-primary.
const double _destructiveHover = 0.16;

// How much content-on-photo hover mixes into the frosted on-photo fill.
const double _onPhotoHover = 0.14;

// A pressed button settles to this scale (off under reduced motion).
const double _pressScale = 0.97;

// The dock lays its summary and actions side by side only while the summary keeps at least this
// share of the width; below it the actions drop under the summary at full width.
const double _summaryMinShare = 0.35;

/// Visual weight of a [CbButton].
enum CbButtonKind {
  /// The main action of a view: ink fill (`accent`: near-black in light, near-white in dark) with
  /// a `content-on-accent` label, brass icons and a brass hairline.
  primary,

  /// The brass signature call to action: "Book now" / "Reservar", "Pay with Bitcoin" / "Pagar
  /// con Bitcoin". At most one per view.
  signature,

  /// Supporting actions: an outline on the ground, no fill until hovered.
  secondary,

  /// Low-emphasis actions such as "Cancel" / "Cancelar" or "Clear dates" / "Borrar fechas": no
  /// fill or edge until hovered.
  tertiary,

  /// Actions that remove something for good, such as "Remove listing" / "Quitar anuncio".
  destructive,

  /// Over photographs: a frosted `background-on-photo` fill with `content-on-photo` text, such as
  /// "Show all photos" / "Ver todas las fotos" on the photo grid.
  onPhoto,
}

/// Height of a [CbButton]. The hit area is always at least `CbSize.touchTarget` (44).
enum CbButtonSize {
  /// 32px: inline controls inside another control. Hit area 44.
  xsmall,

  /// 36px: dense rows, cards, toolbars and the header. Hit area 44.
  small,

  /// 48px: the default, the same height as a medium text field.
  medium,

  /// 56px: the main action docked at the bottom of a sheet or screen.
  large,
}

/// Corner style of a [CbButton].
enum CbButtonShape {
  /// Fully rounded: the default everywhere.
  pill,

  /// `radius-200` corners, for full-width buttons docked to a form or sheet edge.
  rounded,
}

/// Colors of a button-like control in the active theme: the [fill] at rest, while [hover]ed and
/// while [pressed]; the [label] and [icon] colors; and the [edge] at rest and [edgeActive] while
/// hovered or focused (transparent when the kind has no edge).
typedef CbButtonColors = ({Color fill, Color hover, Color pressed, Color label, Color icon, Color edge, Color edgeActive});

/// Colors for a button of [kind] in the active theme. [toggled] gives the signature colors of a
/// toggle that is on. Hand-drawn controls that must match a [CbButton] use this too.
CbButtonColors cbButtonColors(BuildContext context, CbButtonKind kind, {bool toggled = false}) {
  final c = context.cb;
  if (toggled || kind == CbButtonKind.signature) {
    return (
      fill: c.signature,
      hover: c.signatureHover,
      pressed: c.signature,
      label: c.contentOnSignature,
      icon: c.contentOnSignature,
      edge: c.signature,
      edgeActive: c.signatureHover,
    );
  }
  const clear = Color(0x00000000);
  switch (kind) {
    case CbButtonKind.primary:
      return (
        fill: c.accent,
        hover: c.accentHover,
        // A press sets the hover lift back down.
        pressed: c.accent,
        label: c.contentOnAccent,
        icon: cbEnsureContrast(c.brass, c.accent, _iconContrast),
        edge: c.brass.withValues(alpha: _edgeRest),
        edgeActive: c.brass,
      );
    case CbButtonKind.secondary:
      return (
        fill: clear,
        hover: c.backgroundTertiary,
        pressed: c.backgroundTertiary,
        label: c.contentPrimary,
        icon: c.contentPrimary,
        edge: c.borderOpaque,
        edgeActive: c.contentPrimary,
      );
    case CbButtonKind.tertiary:
      return (
        fill: clear,
        hover: c.backgroundTertiary,
        pressed: c.backgroundTertiary,
        label: c.contentPrimary,
        icon: c.contentPrimary,
        edge: clear,
        edgeActive: clear,
      );
    case CbButtonKind.destructive:
      final tone = cbToneColors(context, CbTone.negative);
      // Hover moves away from the label color, so the label's contrast only grows.
      final hover = cbLerpOklch(tone.solid, c.contentPrimary, _destructiveHover);
      return (fill: tone.solid, hover: hover, pressed: tone.solid, label: tone.onSolid, icon: tone.onSolid, edge: clear, edgeActive: clear);
    case CbButtonKind.onPhoto:
      final hover = Color.alphaBlend(c.contentOnPhoto.withValues(alpha: _onPhotoHover), c.backgroundOnPhoto);
      return (
        fill: c.backgroundOnPhoto,
        hover: hover,
        pressed: c.backgroundOnPhoto,
        label: c.contentOnPhoto,
        icon: c.contentOnPhoto,
        edge: clear,
        edgeActive: clear,
      );
    case CbButtonKind.signature:
      throw StateError('handled above');
  }
}

/// Height, horizontal padding, icon size and label style of a [CbButtonSize].
({double height, double padding, double icon, TextStyle text}) _metrics(CbButtonSize size) => switch (size) {
      CbButtonSize.xsmall => (height: CbSize.controlXsmall, padding: CbSpace.s300, icon: CbSize.iconSmall, text: CbType.labelSmall),
      CbButtonSize.small => (height: CbSize.controlSmall, padding: CbSpace.s300, icon: CbSize.iconSmall, text: CbType.labelSmall),
      CbButtonSize.medium => (height: CbSize.controlMedium, padding: CbSpace.s400, icon: CbSize.iconMedium, text: CbType.labelMedium),
      CbButtonSize.large => (height: CbSize.controlLarge, padding: CbSpace.s500, icon: CbSize.iconMedium, text: CbType.labelLarge),
    };

void _ignore() {}

/// A labeled action button: primary (ink), signature (brass), secondary, tertiary, destructive or
/// on-photo, in four sizes, with optional icons, a loading state, full width and a toggle mode.
///
/// Built on [CbPressable]: hover lifts the fill, a press settles it (and scales the button
/// slightly, `instant`), keyboard focus draws the 2px `focus-ring`, Enter and Space activate. The
/// label stays on one line and ellipsizes; the full label is always spoken. Inside a
/// [CbButtonGroup] the button fills the width the group gives it.
class CbButton extends StatelessWidget {
  /// Creates a button; [onPressed] null shows the disabled state.
  const CbButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.kind = CbButtonKind.primary,
    this.size = CbButtonSize.medium,
    this.shape = CbButtonShape.pill,
    this.leadingIcon,
    this.trailingIcon,
    this.loading = false,
    this.fullWidth = false,
    this.toggled,
    this.toggledIcon,
    this.link = false,
    this.semanticLabel,
    this.hint,
    this.focusNode,
    this.autofocus = false,
  });

  /// What happens when pressed, in sentence case and in the active language: "Check
  /// availability" / "Ver disponibilidad".
  final String label;

  /// Called on tap, Enter or Space. Null shows the disabled state.
  final VoidCallback? onPressed;

  /// Visual weight. Use one [CbButtonKind.primary] or [CbButtonKind.signature] per view.
  final CbButtonKind kind;

  /// Height: xsmall 32, small 36, medium 48, large 56. The hit area is always at least 44.
  final CbButtonSize size;

  /// Pill (default) or rounded rectangle.
  final CbButtonShape shape;

  /// Icon before the label that reinforces it, from `Icons.*_rounded`.
  final IconData? leadingIcon;

  /// Icon after the label that signals what comes next: an arrow, a chevron.
  final IconData? trailingIcon;

  /// Replaces the leading icon with a spinner and ignores presses. The button keeps its focus and
  /// is announced as "<label>, loading" / "<label>, cargando".
  final bool loading;

  /// Stretches to the parent's width. Automatic inside a [CbButtonGroup].
  final bool fullWidth;

  /// Toggle state. Non-null makes this a toggle button, announced as pressed or not; true shows
  /// the signature colors.
  final bool? toggled;

  /// Leading icon while [toggled] is true, e.g. a filled heart.
  final IconData? toggledIcon;

  /// Announces the button as a link, for navigation and `tel:` or `https://wa.me` targets.
  final bool link;

  /// Overrides the spoken label when the visible one needs context: "Edit Sample apartment".
  final String? semanticLabel;

  /// Spoken after the label, e.g. "Opens WhatsApp" / "Abre WhatsApp".
  final String? hint;

  /// Focus node for keyboard control.
  final FocusNode? focusNode;

  /// Requests focus on first build.
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final on = toggled ?? false;
    final colors = cbButtonColors(context, kind, toggled: on);
    final m = _metrics(size);
    final radius = BorderRadius.circular(shape == CbButtonShape.pill ? CbRadius.pill : CbRadius.r200);
    final inGroup = _CbGroupScope.of(context);
    final fill = fullWidth || inGroup;
    final lead = on ? (toggledIcon ?? leadingIcon) : leadingIcon;
    final spoken = semanticLabel ?? label;
    final duration = context.cbDuration(CbDuration.fast);
    final reduceMotion = context.cbReduceMotion;
    return Semantics(
      liveRegion: loading,
      child: CbPressable(
        // While loading the button stays enabled, so it keeps keyboard focus, but ignores presses.
        onPressed: onPressed == null ? null : (loading ? _ignore : onPressed),
        semanticLabel: loading ? '$spoken, ${const CbCopy('loading', 'cargando').of(context)}' : spoken,
        hint: hint,
        toggled: toggled,
        link: link,
        excludeSemantics: true,
        focusNode: focusNode,
        autofocus: autofocus,
        borderRadius: radius,
        builder: (context, s) {
          final background = s.pressed ? colors.pressed : (s.hovered ? colors.hover : colors.fill);
          Widget body = AnimatedContainer(
            duration: duration,
            curve: CbEasing.standard,
            // A floor, not a fixed height, so a taller text scale grows the button instead of
            // clipping the label.
            constraints: BoxConstraints(minHeight: m.height),
            // The hairline sits inside the padding, so every kind has the same width.
            padding: EdgeInsets.symmetric(horizontal: m.padding - CbStroke.hairline),
            decoration: BoxDecoration(
              color: background,
              borderRadius: radius,
              border: Border.all(color: s.hovered || s.focused ? colors.edgeActive : colors.edge, width: CbStroke.hairline),
            ),
            child: Row(
              mainAxisSize: fill ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (loading)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: CbSpace.s200),
                    child: CbButtonSpinner(size: m.icon, color: colors.icon),
                  )
                else if (lead != null)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: CbSpace.s200),
                    child: Icon(lead, size: m.icon, color: colors.icon),
                  ),
                Flexible(
                  child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: m.text.copyWith(color: colors.label)),
                ),
                if (trailingIcon != null)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(start: CbSpace.s200),
                    child: Icon(trailingIcon, size: m.icon, color: colors.icon),
                  ),
              ],
            ),
          );
          // Full width sits outside the animated box: tweening between an infinite and a finite
          // width asserts when one element switches between a full-width and a compact button.
          // In a group the parent sets the width; an infinite width would break its measuring.
          if (fullWidth && !inGroup) body = SizedBox(width: double.infinity, child: body);
          return AnimatedOpacity(
            opacity: onPressed == null ? CbOpacity.disabled : 1,
            duration: duration,
            child: AnimatedScale(
              scale: s.pressed && !reduceMotion ? _pressScale : 1,
              duration: context.cbDuration(CbDuration.instant),
              curve: CbEasing.standard,
              child: body,
            ),
          );
        },
      ),
    );
  }
}

/// The small progress ring of a loading button: spins in [color], or shows a still
/// three-quarter ring under reduced motion. Decorative; the button announces the loading state.
class CbButtonSpinner extends StatelessWidget {
  /// Creates a spinner [size] pixels square.
  const CbButtonSpinner({super.key, required this.size, required this.color});

  /// Outer diameter, usually the button's icon size.
  final double size;

  /// Ring color, usually the button's icon color.
  final Color color;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: SizedBox.square(
          // The ring sits inside the icon box so the label does not move when loading starts.
          dimension: size - CbStroke.thick,
          child: CircularProgressIndicator(
            strokeWidth: CbStroke.thick,
            color: color,
            // A still ring under reduced motion: the label still says "loading".
            value: context.cbReduceMotion ? 0.75 : null,
          ),
        ),
      );
}

/// Lays related buttons side by side at equal widths, or stacks them at full width.
///
/// A horizontal group stacks on its own when its buttons no longer fit side by side at their
/// natural widths, which happens with longer Spanish labels on phones: "Pay via the listing" /
/// "Pagar a través del anuncio". In a row the last child sits at the trailing end; once stacked
/// the order reverses so that last child (put the primary action last) is on top.
class CbButtonGroup extends StatelessWidget {
  /// Creates a group.
  const CbButtonGroup({super.key, required this.children, this.axis = Axis.horizontal, this.equalWidth = true});

  /// The buttons, primary action last.
  final List<Widget> children;

  /// [Axis.horizontal] sits side by side while they fit; [Axis.vertical] always stacks.
  final Axis axis;

  /// Gives every button in a row the same width. Off: each keeps its natural width and the row
  /// packs to the trailing edge (dialog and card actions).
  final bool equalWidth;

  @override
  Widget build(BuildContext context) => _CbGroupScope(
        child: _CbFlow(
          gap: CbSpace.s300,
          equal: equalWidth,
          stack: axis == Axis.vertical,
          reverseStack: true,
          textDirection: Directionality.of(context),
          children: children,
        ),
      );
}

/// Actions pinned to the bottom of a sheet or screen, with an optional [summary] at the start
/// (price and dates of a stay) and a [helper] line under them.
///
/// The dock draws a hairline and the sticky shadow (`shadow-200`) on its top edge and pads for
/// the device's bottom safe area. While the summary keeps about a third of the width, summary and
/// actions share one row; otherwise the actions drop under the summary at full width.
class CbButtonDock extends StatelessWidget {
  /// Creates a dock.
  const CbButtonDock({super.key, required this.primary, this.secondary, this.summary, this.helper, this.axis = Axis.horizontal});

  /// The main action, usually a large primary or signature [CbButton].
  final Widget primary;

  /// An optional supporting action, placed before [primary] (above it once stacked).
  final Widget? secondary;

  /// Content at the start: a price, dates, a selection count.
  final Widget? summary;

  /// One short line under the actions: "You won't be charged yet" / "Aún no se te cobrará".
  final String? helper;

  /// [Axis.vertical] always stacks the two actions.
  final Axis axis;

  @override
  Widget build(BuildContext context) {
    final c = context.cb;
    final actions = CbButtonGroup(axis: axis, children: [?secondary, primary]);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.backgroundPrimary,
        border: Border(top: BorderSide(color: c.borderSubtle, width: CbStroke.hairline)),
        boxShadow: context.cbShadows.s200,
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(CbSpace.s400, CbSpace.s300, CbSpace.s400, CbSpace.s300 + MediaQuery.paddingOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (summary == null)
              actions
            else
              _CbFlow(
                gap: CbSpace.s400,
                leadShare: _summaryMinShare,
                textDirection: Directionality.of(context),
                children: [summary!, actions],
              ),
            if (helper != null)
              Padding(
                padding: const EdgeInsets.only(top: CbSpace.s200),
                child: Text(helper!, textAlign: TextAlign.center, style: CbType.paragraphXsmall.copyWith(color: c.contentSecondary)),
              ),
          ],
        ),
      ),
    );
  }
}

/// Tells [CbButton]s below a [CbButtonGroup] to fill the width the group gives them.
class _CbGroupScope extends InheritedWidget {
  const _CbGroupScope({required super.child});

  static bool of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<_CbGroupScope>() != null;

  @override
  bool updateShouldNotify(_CbGroupScope oldWidget) => false;
}

/// Places its children in one row while they fit, else stacks them at full width.
///
/// Without [leadShare] the row is a button row: equal widths (each as wide as the widest natural
/// width) or natural widths packed to the trailing edge. With [leadShare] the first child takes
/// whatever the others leave, and the row holds only while that is at least [leadShare] of the
/// width.
class _CbFlow extends MultiChildRenderObjectWidget {
  const _CbFlow({
    required super.children,
    required this.gap,
    required this.textDirection,
    this.equal = true,
    this.stack = false,
    this.reverseStack = false,
    this.leadShare,
  });

  final double gap;
  final TextDirection textDirection;
  final bool equal;
  final bool stack;
  final bool reverseStack;
  final double? leadShare;

  @override
  _RenderCbFlow createRenderObject(BuildContext context) =>
      _RenderCbFlow(gap: gap, textDirection: textDirection, equal: equal, stack: stack, reverseStack: reverseStack, leadShare: leadShare);

  @override
  void updateRenderObject(BuildContext context, _RenderCbFlow renderObject) {
    renderObject
      ..gap = gap
      ..textDirection = textDirection
      ..equal = equal
      ..stack = stack
      ..reverseStack = reverseStack
      ..leadShare = leadShare;
  }
}

class _CbFlowData extends ContainerBoxParentData<RenderBox> {}

class _RenderCbFlow extends RenderBox
    with ContainerRenderObjectMixin<RenderBox, _CbFlowData>, RenderBoxContainerDefaultsMixin<RenderBox, _CbFlowData> {
  _RenderCbFlow({
    required double gap,
    required TextDirection textDirection,
    required bool equal,
    required bool stack,
    required bool reverseStack,
    required double? leadShare,
  })  : _gap = gap,
        _textDirection = textDirection,
        _equal = equal,
        _stack = stack,
        _reverseStack = reverseStack,
        _leadShare = leadShare;

  double _gap;
  set gap(double v) {
    if (v == _gap) return;
    _gap = v;
    markNeedsLayout();
  }

  TextDirection _textDirection;
  set textDirection(TextDirection v) {
    if (v == _textDirection) return;
    _textDirection = v;
    markNeedsLayout();
  }

  bool _equal;
  set equal(bool v) {
    if (v == _equal) return;
    _equal = v;
    markNeedsLayout();
  }

  bool _stack;
  set stack(bool v) {
    if (v == _stack) return;
    _stack = v;
    markNeedsLayout();
  }

  bool _reverseStack;
  set reverseStack(bool v) {
    if (v == _reverseStack) return;
    _reverseStack = v;
    markNeedsLayout();
  }

  double? _leadShare;
  set leadShare(double? v) {
    if (v == _leadShare) return;
    _leadShare = v;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _CbFlowData) child.parentData = _CbFlowData();
  }

  List<RenderBox> get _children {
    final list = <RenderBox>[];
    var child = firstChild;
    while (child != null) {
      list.add(child);
      child = childAfter(child);
    }
    return list;
  }

  double _natural(RenderBox child) => child.getMaxIntrinsicWidth(double.infinity);

  double _gaps(int n) => n > 1 ? _gap * (n - 1) : 0;

  /// Widths for a row in [maxWidth], or null when the children must stack.
  List<double>? _rowWidths(List<RenderBox> kids, double maxWidth) {
    if (_stack || kids.isEmpty || !maxWidth.isFinite) return null;
    final naturals = [for (final k in kids) _natural(k)];
    if (naturals.any((w) => !w.isFinite)) return null;
    final share = _leadShare;
    if (share != null) {
      final rest = naturals.skip(1).fold<double>(0, (a, b) => a + b);
      final lead = maxWidth - rest - _gaps(kids.length);
      if (lead < maxWidth * share) return null;
      return [lead, ...naturals.skip(1)];
    }
    if (_equal) {
      final each = (maxWidth - _gaps(kids.length)) / kids.length;
      if (naturals.any((w) => w > each)) return null;
      return [for (final _ in kids) each];
    }
    final total = naturals.fold<double>(0, (a, b) => a + b) + _gaps(kids.length);
    return total <= maxWidth ? naturals : null;
  }

  Size _layout(BoxConstraints constraints, ChildLayouter layoutChild, {bool place = false}) {
    final kids = _children;
    if (kids.isEmpty) return constraints.smallest;
    final maxWidth = constraints.maxWidth;
    final widths = _rowWidths(kids, maxWidth);
    if (widths != null) {
      final sizes = [for (var i = 0; i < kids.length; i++) layoutChild(kids[i], BoxConstraints.tightFor(width: widths[i]))];
      final height = sizes.fold<double>(0, (a, s) => s.height > a ? s.height : a);
      final used = widths.fold<double>(0, (a, b) => a + b) + _gaps(kids.length);
      final width = maxWidth.isFinite ? maxWidth : used;
      if (place) {
        // Natural-width rows pack to the trailing edge; the others fill the row.
        var x = width - used;
        for (var i = 0; i < kids.length; i++) {
          final w = widths[i];
          final dx = _textDirection == TextDirection.ltr ? x : width - x - w;
          (kids[i].parentData! as _CbFlowData).offset = Offset(dx, (height - sizes[i].height) / 2);
          x += w + _gap;
        }
      }
      return constraints.constrain(Size(width, height));
    }
    final order = _reverseStack ? kids.reversed.toList() : kids;
    final childConstraints = maxWidth.isFinite ? BoxConstraints.tightFor(width: maxWidth) : const BoxConstraints();
    var y = 0.0;
    var width = 0.0;
    for (var i = 0; i < order.length; i++) {
      final size = layoutChild(order[i], childConstraints);
      if (place) (order[i].parentData! as _CbFlowData).offset = Offset(0, y);
      y += size.height + (i < order.length - 1 ? _gap : 0);
      if (size.width > width) width = size.width;
    }
    return constraints.constrain(Size(maxWidth.isFinite ? maxWidth : width, y));
  }

  @override
  void performLayout() {
    size = _layout(constraints, ChildLayoutHelper.layoutChild, place: true);
  }

  @override
  Size computeDryLayout(covariant BoxConstraints constraints) => _layout(constraints, ChildLayoutHelper.dryLayoutChild);

  @override
  double computeMinIntrinsicWidth(double height) =>
      _children.fold<double>(0, (a, k) => k.getMinIntrinsicWidth(double.infinity) > a ? k.getMinIntrinsicWidth(double.infinity) : a);

  @override
  double computeMaxIntrinsicWidth(double height) {
    final kids = _children;
    if (kids.isEmpty) return 0;
    final naturals = [for (final k in kids) _natural(k)];
    if (_equal && _leadShare == null) {
      final widest = naturals.fold<double>(0, (a, b) => b > a ? b : a);
      return widest * kids.length + _gaps(kids.length);
    }
    return naturals.fold<double>(0, (a, b) => a + b) + _gaps(kids.length);
  }

  @override
  double computeMinIntrinsicHeight(double width) => _layout(BoxConstraints(maxWidth: width), ChildLayoutHelper.dryLayoutChild).height;

  @override
  double computeMaxIntrinsicHeight(double width) => computeMinIntrinsicHeight(width);

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) => defaultComputeDistanceToHighestActualBaseline(baseline);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) => defaultHitTestChildren(result, position: position);

  @override
  void paint(PaintingContext context, Offset offset) => defaultPaint(context, offset);
}
