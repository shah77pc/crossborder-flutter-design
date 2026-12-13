import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/interaction.dart';
import '../../foundation/theme.dart';
import '../../foundation/tokens.dart';
import 'field.dart';

/// One option of a [CbSegmentedControl].
@immutable
class CbSegment<T> {
  /// Creates a segment; give it a [label], an [icon] or both.
  const CbSegment(this.value, {this.label, this.icon, this.semanticLabel, this.enabled = true})
      : assert(label != null || icon != null, 'A segment needs a label or an icon.'),
        assert(label != null || semanticLabel != null, 'Icon-only segments need a semanticLabel.');

  /// The value reported when chosen.
  final T value;

  /// Visible label: "MXN", "Map" / "Mapa".
  final String? label;

  /// Leading 20px icon, `Icons.*_rounded`.
  final IconData? icon;

  /// Spoken name; required for icon-only segments.
  final String? semanticLabel;

  /// False disables this segment only.
  final bool enabled;
}

/// Two to five mutually exclusive views or modes, switched in place: prices in MXN or USD, the
/// browse page as map or list, admin filters. Each change applies at once; use a radio group when
/// the choice is submitted with a form.
///
/// A pill track in `backgroundTertiary`; the selected segment is an `accent` fill with
/// `contentOnAccent` text, so the choice reads without color hue. Colors cross-fade over
/// `CbDuration.fast` (instant under reduced motion). One Tab stop; Left and Right (and Home and
/// End) move and select, as tabs with automatic activation do. Each segment is spoken as one of a
/// set with its selected state, after the group's [semanticLabel].
class CbSegmentedControl<T> extends StatefulWidget {
  /// Creates a segmented control. [onChanged] null disables it.
  const CbSegmentedControl({
    super.key,
    required this.segments,
    required this.value,
    required this.onChanged,
    this.semanticLabel,
    this.size = CbFieldSize.medium,
    this.fullWidth = false,
  }) : assert(segments.length >= 2, 'Use at least two segments.');

  /// The segments, in display order.
  final List<CbSegment<T>> segments;

  /// The selected value.
  final T value;

  /// Called with the chosen value. Null disables the control.
  final ValueChanged<T>? onChanged;

  /// Spoken name of the group: "Currency" / "Moneda".
  final String? semanticLabel;

  /// Track height: small 36px, medium 44px, large 48px. Every segment keeps a 44px-tall target,
  /// so the small track sits centered in a 44px row.
  final CbFieldSize size;

  /// Stretches to the available width with equal segments; long labels then ellipsize, and the
  /// full label stays in the spoken name.
  final bool fullWidth;

  @override
  State<CbSegmentedControl<T>> createState() => _CbSegmentedControlState<T>();
}

// Air between the track and the selected fill.
const double _trackPadding = CbSpace.s0;

class _CbSegmentedControlState<T> extends State<CbSegmentedControl<T>> with CbRovingFocus {
  bool _enabledAt(int i) => widget.onChanged != null && widget.segments[i].enabled;

  int get _selected => widget.segments.indexWhere((s) => s.value == widget.value);

  double get _height => switch (widget.size) {
        CbFieldSize.small => CbSize.controlSmall,
        CbFieldSize.medium => CbSize.touchTarget,
        CbFieldSize.large => CbSize.controlMedium,
      };

  void _select(int i) {
    if (!_enabledAt(i)) return;
    focusNodes[i].requestFocus();
    if (widget.segments[i].value != widget.value) widget.onChanged!(widget.segments[i].value);
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return KeyEventResult.ignored;
    final from = focusNodes.indexWhere((n) => n.hasFocus);
    if (from < 0) return KeyEventResult.ignored;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final key = event.logicalKey;
    final count = widget.segments.length;
    int? target;
    if (key == LogicalKeyboardKey.home) {
      target = List.generate(count, (i) => i).firstWhere(_enabledAt, orElse: () => from);
    } else if (key == LogicalKeyboardKey.end) {
      target = List.generate(count, (i) => count - 1 - i).firstWhere(_enabledAt, orElse: () => from);
    } else {
      final forward = rtl ? LogicalKeyboardKey.arrowLeft : LogicalKeyboardKey.arrowRight;
      final back = rtl ? LogicalKeyboardKey.arrowRight : LogicalKeyboardKey.arrowLeft;
      final delta = key == forward ? 1 : key == back ? -1 : 0;
      if (delta == 0) return KeyEventResult.ignored;
      for (var step = 1; step < count; step++) {
        final i = (from + delta * step) % count;
        if (_enabledAt(i)) {
          target = i;
          break;
        }
      }
    }
    if (target != null) _select(target);
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    syncFocusNodes(widget.segments.length);
    final selected = _selected;
    syncTabStop(selected >= 0 && _enabledAt(selected) ? selected : List.generate(widget.segments.length, (i) => i).firstWhere(_enabledAt, orElse: () => -1));
    final c = context.cb;
    final radius = BorderRadius.circular(CbRadius.pill);
    final segments = [
      for (var i = 0; i < widget.segments.length; i++)
        _SegmentButton(
          segment: widget.segments[i],
          selected: i == selected,
          height: _height - _trackPadding * 2,
          fullWidth: widget.fullWidth,
          focusNode: focusNodes[i],
          onPressed: _enabledAt(i) ? () => _select(i) : null,
        ),
    ];
    // The pill is drawn behind the segments, so a track shorter than the touch target still gives
    // every segment a 44px-tall hit area.
    final track = SizedBox(
      height: _height < CbSize.touchTarget ? CbSize.touchTarget : _height,
      child: Stack(alignment: Alignment.center, children: [
        Positioned(
          left: 0,
          right: 0,
          child: Container(height: _height, decoration: BoxDecoration(color: c.backgroundTertiary, borderRadius: radius)),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: _trackPadding),
          child: Row(
            mainAxisSize: widget.fullWidth ? MainAxisSize.max : MainAxisSize.min,
            children: [for (final s in segments) widget.fullWidth ? Expanded(child: s) : s],
          ),
        ),
      ]),
    );
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: widget.semanticLabel,
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onKeyEvent: _onKey,
        // Without fullWidth the track hugs its segments even inside a stretching parent.
        child: widget.fullWidth ? track : Align(alignment: AlignmentDirectional.centerStart, heightFactor: 1, child: track),
      ),
    );
  }
}

class _SegmentButton<T> extends StatelessWidget {
  const _SegmentButton({
    required this.segment,
    required this.selected,
    required this.height,
    required this.fullWidth,
    required this.focusNode,
    required this.onPressed,
  });

  final CbSegment<T> segment;
  final bool selected;
  final double height;
  final bool fullWidth;
  final FocusNode focusNode;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return CbPressable(
      onPressed: onPressed,
      semanticLabel: segment.semanticLabel ?? segment.label,
      button: false,
      selected: selected,
      checked: selected,
      inMutuallyExclusiveGroup: true,
      excludeSemantics: true,
      focusNode: focusNode,
      borderRadius: BorderRadius.circular(CbRadius.pill),
      // A 44px target around the visual pill, which stays centered (the focus ring hugs it).
      builder: (context, s) {
        final c = context.cb;
        final Color fill;
        final Color content;
        if (selected) {
          fill = s.enabled ? (s.active ? c.accentHover : c.accent) : c.contentDisabled;
          content = s.enabled ? c.contentOnAccent : c.fieldFillDisabled;
        } else {
          fill = s.active ? c.accentSubtle : Colors.transparent;
          content = s.enabled ? (s.active ? c.contentPrimary : c.contentSecondary) : c.contentDisabled;
        }
        final label = segment.label;
        return AnimatedContainer(
          duration: context.cbDuration(CbDuration.fast),
          curve: CbEasing.standard,
          height: height,
          // Full-width segments fill their equal share; others hug their label.
          width: fullWidth ? double.infinity : null,
          padding: const EdgeInsets.symmetric(horizontal: CbSpace.s400),
          decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(CbRadius.pill)),
          child: Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
            if (segment.icon != null) Icon(segment.icon, size: CbSize.iconMedium, color: content),
            if (segment.icon != null && label != null) const SizedBox(width: CbSpace.s200),
            if (label != null)
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: CbType.labelMedium.copyWith(color: content),
                ),
              ),
          ]),
        );
      },
    );
  }
}
