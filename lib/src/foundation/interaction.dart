import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';

import 'theme.dart';
import 'tokens.dart';

/// Live interaction state passed to a [CbPressable] builder.
@immutable
class CbInteraction {
  /// Creates an interaction snapshot; every flag defaults to the resting, enabled state.
  const CbInteraction({this.hovered = false, this.pressed = false, this.focused = false, this.enabled = true});

  /// The pointer is over an enabled control.
  final bool hovered;

  /// A pointer is down on an enabled control.
  final bool pressed;

  /// The control shows its keyboard focus ring.
  final bool focused;

  /// The control reacts to input.
  final bool enabled;

  /// Hovered or pressed: the moment a fill shifts to its hover color.
  bool get active => hovered || pressed;
}

/// Draws the 2px `focus-ring` outline, offset 2px outside [child], while [visible] is true.
///
/// [CbPressable] uses it for every tappable control; use it directly for custom controls that
/// manage their own focus (text fields, calendar grids, sliders).
class CbFocusRing extends StatelessWidget {
  /// Wraps [child] in a focus ring shown while [visible].
  const CbFocusRing({
    super.key,
    required this.visible,
    this.borderRadius = const BorderRadius.all(Radius.circular(CbRadius.pill)),
    required this.child,
  });

  /// Whether the ring shows. Pass the keyboard-focus highlight, not plain focus, so pointer
  /// users do not see rings.
  final bool visible;

  /// The corners of [child]; the ring follows them, grown by its offset.
  final BorderRadius borderRadius;

  /// The focused control.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    const outset = CbStroke.focusRing + CbStroke.focusOffset;
    return Stack(
      clipBehavior: Clip.none,
      // Passthrough keeps the parent's constraints, so a ring around a full-width control does
      // not shrink it to its content.
      fit: StackFit.passthrough,
      children: [
        child,
        if (visible)
          Positioned(
            left: -outset,
            top: -outset,
            right: -outset,
            bottom: -outset,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border.all(color: context.cb.focusRing, width: CbStroke.focusRing),
                  borderRadius: borderRadius.add(const BorderRadius.all(Radius.circular(outset))),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// The shared tappable surface: hover, press and keyboard focus states, Enter and Space
/// activation, one semantics node (button or link) and the [CbFocusRing]. Every CrossBorder
/// control builds on it so they all behave the same way.
///
/// ```dart
/// CbPressable(
///   onPressed: onSave,
///   semanticLabel: 'Save Sample apartment',
///   builder: (context, state) => Icon(
///     Icons.favorite_border_rounded,
///     color: state.active ? context.cb.contentPrimary : context.cb.contentSecondary,
///   ),
/// )
/// ```
class CbPressable extends StatefulWidget {
  /// Creates a pressable surface; [onPressed] and [onLongPress] both null disables it.
  const CbPressable({
    super.key,
    required this.builder,
    this.onPressed,
    this.onLongPress,
    this.onHoverChanged,
    this.onFocusChanged,
    this.semanticLabel,
    this.hint,
    this.button = true,
    this.link = false,
    this.selected,
    this.toggled,
    this.checked,
    this.mixed,
    this.expanded,
    this.inMutuallyExclusiveGroup = false,
    this.focusNode,
    this.autofocus = false,
    this.borderRadius = const BorderRadius.all(Radius.circular(CbRadius.pill)),
    this.excludeSemantics = false,
    this.minSize = const Size(CbSize.touchTarget, CbSize.touchTarget),
    this.mouseCursor,
    this.haptics = true,
    this.centered = true,
  });

  /// Builds the visual for the current [CbInteraction].
  final Widget Function(BuildContext context, CbInteraction state) builder;

  /// Called on tap, Enter or Space. Null (with [onLongPress] null) disables the control.
  final VoidCallback? onPressed;

  /// Called on long press.
  final VoidCallback? onLongPress;

  /// Called when the pointer enters (true) or leaves (false).
  final ValueChanged<bool>? onHoverChanged;

  /// Called when keyboard focus arrives (true) or leaves (false).
  final ValueChanged<bool>? onFocusChanged;

  /// Accessible label. Required when the visual has no text.
  final String? semanticLabel;

  /// Accessible hint, read after the label ("Opens the photo gallery").
  final String? hint;

  /// Exposes the control as a button to assistive tech.
  final bool button;

  /// Exposes the control as a link (it navigates) instead of a button.
  final bool link;

  /// Selected state, e.g. a chosen tab or the active map pin.
  final bool? selected;

  /// Toggled state, e.g. a pressed toggle button or a switch.
  final bool? toggled;

  /// Checked state of checkboxes, radios and selectable tiles.
  final bool? checked;

  /// Indeterminate checkbox ("some selected"); wins over [checked].
  final bool? mixed;

  /// Expanded state of a disclosure such as an accordion header or a select.
  final bool? expanded;

  /// Marks one choice of a single-choice group (radio, segment), read as "1 of n".
  final bool inMutuallyExclusiveGroup;

  /// Focus node to control focus from outside; one is created when null.
  final FocusNode? focusNode;

  /// Requests focus on first build.
  final bool autofocus;

  /// The control's corners; the focus ring follows them.
  final BorderRadius borderRadius;

  /// Replaces the children's semantics with this widget's (set [semanticLabel] then).
  final bool excludeSemantics;

  /// Minimum hit area, 44 by 44 by default. The visual keeps its size, centered.
  final Size minSize;

  /// Pointer cursor; a click cursor when enabled by default.
  final MouseCursor? mouseCursor;

  /// Plays a selection haptic on activation (phones).
  final bool haptics;

  /// Centers a smaller visual inside the [minSize] hit area (the default, for icon buttons and
  /// chips). False passes the parent's constraints straight to the visual, so a pressable card,
  /// row, tab or full-width button fills its slot.
  final bool centered;

  @override
  State<CbPressable> createState() => _CbPressableState();
}

class _CbPressableState extends State<CbPressable> {
  bool _hovered = false;
  bool _pressed = false;
  bool _focused = false;
  FocusNode? _ownNode;

  FocusNode get _node => widget.focusNode ?? (_ownNode ??= FocusNode(debugLabel: 'CbPressable'));

  bool get _enabled => widget.onPressed != null || widget.onLongPress != null;

  @override
  void didUpdateWidget(CbPressable oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A control that becomes disabled under the pointer must not stay hovered or pressed.
    if (!_enabled && (_hovered || _pressed)) {
      _hovered = false;
      _pressed = false;
    }
  }

  @override
  void dispose() {
    _ownNode?.dispose();
    super.dispose();
  }

  // A tap also moves focus here, so arrow keys work right after a click (segments, tabs, grids).
  // Flutter only highlights focus in keyboard mode, so pointer users never see the ring.
  void _tap() {
    if (_node.canRequestFocus) _node.requestFocus();
    _activate();
  }

  void _activate() {
    final onPressed = widget.onPressed;
    if (onPressed == null) return;
    if (widget.haptics) HapticFeedback.selectionClick();
    onPressed();
  }

  void _setHovered(bool value) {
    if (_hovered == value) return;
    setState(() => _hovered = value);
    widget.onHoverChanged?.call(value);
  }

  @override
  Widget build(BuildContext context) {
    final state = CbInteraction(
      hovered: _hovered && _enabled,
      pressed: _pressed && _enabled,
      focused: _focused,
      enabled: _enabled,
    );
    final child = CbFocusRing(
      visible: _focused,
      borderRadius: widget.borderRadius,
      child: widget.builder(context, state),
    );
    return FocusableActionDetector(
      enabled: _enabled,
      focusNode: _node,
      autofocus: widget.autofocus,
      // Focus semantics live on the single Semantics node below, so assistive tech sees one node
      // that is both focusable and tappable.
      includeFocusSemantics: false,
      // Rebuild on any focus change (pointer focus too), so the semantics `focused` flag below
      // never lags behind the node.
      onFocusChange: (_) => setState(() {}),
      mouseCursor: widget.mouseCursor ?? (_enabled ? SystemMouseCursors.click : SystemMouseCursors.basic),
      onShowFocusHighlight: (value) {
        if (_focused == value) return;
        setState(() => _focused = value);
        widget.onFocusChanged?.call(value);
      },
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => _activate()),
        ButtonActivateIntent: CallbackAction<ButtonActivateIntent>(onInvoke: (_) => _activate()),
      },
      child: Semantics(
        container: true,
        focusable: _enabled,
        focused: _node.hasFocus,
        button: widget.button && !widget.link,
        link: widget.link,
        enabled: _enabled,
        selected: widget.selected,
        toggled: widget.toggled,
        checked: widget.mixed == true ? null : widget.checked,
        mixed: widget.mixed,
        expanded: widget.expanded,
        inMutuallyExclusiveGroup: widget.inMutuallyExclusiveGroup,
        label: widget.semanticLabel,
        hint: widget.hint,
        excludeSemantics: widget.excludeSemantics,
        onTap: widget.onPressed == null ? null : _activate,
        onLongPress: widget.onLongPress,
        onFocus: _enabled ? _node.requestFocus : null,
        // Hover has its own region so enter and exit always arrive, whatever the focus mode.
        child: MouseRegion(
          onEnter: (_) => _setHovered(true),
          onExit: (_) => _setHovered(false),
          // The Semantics above already carries tap and long press; the detector's own
          // semantics would add a second, unlabeled tap node.
          child: GestureDetector(
            excludeFromSemantics: true,
            behavior: HitTestBehavior.opaque,
            onTapDown: _enabled ? (_) => setState(() => _pressed = true) : null,
            onTapUp: _enabled ? (_) => setState(() => _pressed = false) : null,
            onTapCancel: _enabled ? () => setState(() => _pressed = false) : null,
            onTap: widget.onPressed == null ? null : _tap,
            onLongPress: widget.onLongPress,
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: widget.minSize.width, minHeight: widget.minSize.height),
              child: widget.centered ? Align(widthFactor: 1, heightFactor: 1, child: child) : child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Roving focus for a group of options (segments, tabs, chips, payment cards): one [FocusNode]
/// per option and only one of them in the Tab order, so Tab enters and leaves the group while
/// the arrow keys move within it. Call [syncFocusNodes] and [syncTabStop] at the top of `build`.
mixin CbRovingFocus<W extends StatefulWidget> on State<W> {
  List<FocusNode> _rovingNodes = const [];

  /// The option nodes, one per option; pass each to its [CbPressable.focusNode].
  List<FocusNode> get focusNodes => _rovingNodes;

  /// Makes sure there is exactly one node per option, keeping the existing ones and adding or
  /// removing at the end when [count] changes.
  void syncFocusNodes(int count) {
    if (_rovingNodes.length == count) return;
    if (count > _rovingNodes.length) {
      _rovingNodes = [
        ..._rovingNodes,
        for (var i = _rovingNodes.length; i < count; i++) FocusNode(debugLabel: 'option $i'),
      ];
      return;
    }
    final removed = _rovingNodes.sublist(count);
    _rovingNodes = _rovingNodes.sublist(0, count);
    // The previous frame's options still hold the removed nodes until this build replaces them,
    // so they are disposed after the frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final node in removed) {
        node.dispose();
      }
    });
  }

  /// Keeps only option [index] (usually the selected one) reachable with Tab; -1 removes all.
  void syncTabStop(int index) {
    for (var i = 0; i < _rovingNodes.length; i++) {
      _rovingNodes[i].skipTraversal = i != index;
    }
  }

  /// Moves focus by [delta] options, wrapping at the ends and skipping options that cannot take
  /// focus (disabled ones), and returns the new index; [from] when no other option can.
  int moveFocus(int from, int delta) {
    final n = _rovingNodes.length;
    if (n == 0 || delta == 0) return from;
    var next = from;
    for (var step = 0; step < n; step++) {
      next = (next + delta) % n;
      if (next == from) return from;
      if (_rovingNodes[next].canRequestFocus) {
        _rovingNodes[next].requestFocus();
        return next;
      }
    }
    return from;
  }

  @override
  void dispose() {
    for (final node in _rovingNodes) {
      node.dispose();
    }
    super.dispose();
  }
}

/// Semantic tone shared by badges, banners, pills, toasts and progress.
enum CbTone {
  /// Plain information with no judgment.
  neutral,

  /// Ink emphasis (selected, current).
  accent,

  /// Tower-glass slate (CrossBorder announcements, verified).
  brand,

  /// Brass (signature moments: booked, favorite, superhost).
  signature,

  /// Success (paid, confirmed, short wait).
  positive,

  /// Caution (expiring hold, slow lane).
  warning,

  /// Error or danger (failed payment, closed lane).
  negative,

  /// Informational (tips, border notices).
  info,
}

/// Resolved colors for a [CbTone] in the active theme.
@immutable
class CbToneColors {
  /// Creates a tone color set.
  const CbToneColors({required this.foreground, required this.background, required this.solid, required this.onSolid});

  /// Text and icon color on [background] (4.5:1).
  final Color foreground;

  /// Subtle fill for banners, pills and tags.
  final Color background;

  /// Strong fill for count badges and progress.
  final Color solid;

  /// Text and icons on [solid] (4.5:1).
  final Color onSolid;
}

/// Colors for [tone] in the active theme. Every foreground pairing meets 4.5:1.
CbToneColors cbToneColors(BuildContext context, CbTone tone) {
  final c = context.cb;
  return switch (tone) {
    CbTone.neutral => CbToneColors(
        foreground: c.contentPrimary, background: c.backgroundTertiary, solid: c.contentPrimary, onSolid: c.backgroundPrimary),
    CbTone.accent => CbToneColors(
        foreground: c.contentPrimary, background: c.accentSubtle, solid: c.accent, onSolid: c.contentOnAccent),
    CbTone.brand => CbToneColors(
        foreground: c.contentBrand, background: c.brandSubtle, solid: c.brand, onSolid: CbPalette.white),
    CbTone.signature => CbToneColors(
        foreground: c.contentPrimary, background: c.signatureSubtle, solid: c.signature, onSolid: c.contentOnSignature),
    CbTone.positive => CbToneColors(
        foreground: c.positive, background: c.positiveSubtle, solid: c.positive, onSolid: c.backgroundPrimary),
    CbTone.warning => CbToneColors(
        foreground: c.warning, background: c.warningSubtle, solid: c.warning, onSolid: c.backgroundPrimary),
    CbTone.negative => CbToneColors(
        foreground: c.negative, background: c.negativeSubtle, solid: c.negative, onSolid: c.backgroundPrimary),
    CbTone.info => CbToneColors(
        foreground: c.info, background: c.infoSubtle, solid: c.info, onSolid: c.backgroundPrimary),
  };
}

/// The default icon for a [CbTone], so state never relies on color alone.
IconData cbToneIcon(CbTone tone) => switch (tone) {
      CbTone.positive => Icons.check_circle_rounded,
      CbTone.warning => Icons.schedule_rounded,
      CbTone.negative => Icons.error_rounded,
      CbTone.signature => Icons.star_rounded,
      CbTone.brand => Icons.verified_rounded,
      CbTone.info || CbTone.accent || CbTone.neutral => Icons.info_rounded,
    };

/// An eyebrow or overline in `label-caps`, upper-cased, in `content-secondary`.
class CbCaption extends StatelessWidget {
  /// Creates a caption; [text] is written in sentence case and upper-cased for display.
  const CbCaption(this.text, {super.key, this.color});

  /// The caption, in sentence case. Screen readers get it as written, not spelled out.
  final String text;

  /// Overrides `content-secondary`.
  final Color? color;

  @override
  Widget build(BuildContext context) => Semantics(
        label: text,
        excludeSemantics: true,
        child: Text(text.toUpperCase(), style: CbType.labelCaps.copyWith(color: color ?? context.cb.contentSecondary)),
      );
}

/// Announces [message] to screen readers without moving focus: "Saved", "Price updated",
/// "Copied". Use [assertive] only for errors that block the task.
void cbAnnounce(BuildContext context, String message, {bool assertive = false}) {
  final view = View.maybeOf(context);
  if (view == null) return;
  SemanticsService.sendAnnouncement(
    view,
    message,
    Directionality.maybeOf(context) ?? TextDirection.ltr,
    assertiveness: assertive ? Assertiveness.assertive : Assertiveness.polite,
  );
}
