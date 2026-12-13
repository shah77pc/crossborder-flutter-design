import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/interaction.dart';
import '../../foundation/locale.dart';
import '../../foundation/theme.dart';
import '../../foundation/tokens.dart';

// Track and thumb geometry. No token covers them: a 4px track reads as a rail, a 24px thumb is an
// easy drag handle, and the thumb's 44px hit area keeps the touch target.
const double _trackHeight = 4;
const double _thumb = 24;

/// Picks one number from a continuous or stepped range: maximum walk to the border crossing,
/// a nightly budget. For two ends of a range use [CbRangeSlider].
///
/// Drag the thumb or tap the track. The thumb is one Tab stop: Arrow Right or Up adds one step
/// (1% of the range without [divisions]), Left or Down takes one away, Page Up and Page Down move
/// a tenth of the range, Home and End jump to the ends. Spoken as an adjustable control with
/// [label] and the formatted value; swipe up or down to change it.
class CbSlider extends StatelessWidget {
  /// Creates a slider. [onChanged] null shows the disabled state.
  const CbSlider({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 1,
    this.divisions,
    this.label,
    this.valueLabel,
    this.onChangeEnd,
  }) : assert(min < max, 'min must be below max');

  /// The current value, clamped to [min]..[max].
  final double value;

  /// Called while dragging and on every key step. Null shows the disabled state.
  final ValueChanged<double>? onChanged;

  /// Called once when a drag or key press ends, e.g. to run the search.
  final ValueChanged<double>? onChangeEnd;

  /// Lowest value.
  final double min;

  /// Highest value.
  final double max;

  /// Number of equal steps; values snap to them. Null allows any value.
  final int? divisions;

  /// Name shown above the track at the start: "Nightly budget" / "Presupuesto por noche".
  final String? label;

  /// Formats the value for display (above the track at the end) and speech:
  /// `(v) => CbFormat.money(lang, CbMoney.mxn(v.round()))`.
  final String Function(double value)? valueLabel;

  @override
  Widget build(BuildContext context) => _SliderCore(
        values: [value],
        min: min,
        max: max,
        divisions: divisions,
        label: label,
        valueLabel: valueLabel,
        thumbLabels: [label],
        onChanged: onChanged == null ? null : (v) => onChanged!(v.first),
        onChangeEnd: onChangeEnd == null ? null : (v) => onChangeEnd!(v.first),
      );
}

/// Picks a low and a high end of a range: nightly price from–to, number of bedrooms.
///
/// Two thumbs, each its own Tab stop with the same keys as [CbSlider]; they never cross (a thumb
/// stops at the other one). Tapping the track moves the nearer thumb. Each thumb is spoken with
/// [startLabel] or [endLabel] and its formatted value; the header shows "low – high".
class CbRangeSlider extends StatelessWidget {
  /// Creates a range slider. [onChanged] null shows the disabled state.
  const CbRangeSlider({
    super.key,
    required this.values,
    required this.onChanged,
    this.min = 0,
    this.max = 1,
    this.divisions,
    this.label,
    this.valueLabel,
    this.startLabel,
    this.endLabel,
    this.onChangeEnd,
  }) : assert(min < max, 'min must be below max');

  /// The current low and high ends.
  final RangeValues values;

  /// Called while dragging and on every key step. Null shows the disabled state.
  final ValueChanged<RangeValues>? onChanged;

  /// Called once when a drag or key press ends.
  final ValueChanged<RangeValues>? onChangeEnd;

  /// Lowest value.
  final double min;

  /// Highest value.
  final double max;

  /// Number of equal steps; values snap to them. Null allows any value.
  final int? divisions;

  /// Name shown above the track: "Price per night" / "Precio por noche".
  final String? label;

  /// Formats a value for display and speech.
  final String Function(double value)? valueLabel;

  /// Spoken name of the low thumb. Defaults to "Minimum" / "Mínimo" after [label].
  final String? startLabel;

  /// Spoken name of the high thumb. Defaults to "Maximum" / "Máximo" after [label].
  final String? endLabel;

  @override
  Widget build(BuildContext context) {
    final lang = context.cbLang;
    return _SliderCore(
      values: [values.start, values.end],
      min: min,
      max: max,
      divisions: divisions,
      label: label,
      valueLabel: valueLabel,
      thumbLabels: [
        startLabel ?? [?label, const CbCopy('Minimum', 'Mínimo').resolve(lang)].join(', '),
        endLabel ?? [?label, const CbCopy('Maximum', 'Máximo').resolve(lang)].join(', '),
      ],
      onChanged: onChanged == null ? null : (v) => onChanged!(RangeValues(v[0], v[1])),
      onChangeEnd: onChangeEnd == null ? null : (v) => onChangeEnd!(RangeValues(v[0], v[1])),
    );
  }
}

class _SliderCore extends StatefulWidget {
  const _SliderCore({
    required this.values,
    required this.min,
    required this.max,
    required this.divisions,
    required this.label,
    required this.valueLabel,
    required this.thumbLabels,
    required this.onChanged,
    required this.onChangeEnd,
  });

  final List<double> values;
  final double min;
  final double max;
  final int? divisions;
  final String? label;
  final String Function(double value)? valueLabel;
  final List<String?> thumbLabels;
  final ValueChanged<List<double>>? onChanged;
  final ValueChanged<List<double>>? onChangeEnd;

  @override
  State<_SliderCore> createState() => _SliderCoreState();
}

class _SliderCoreState extends State<_SliderCore> {
  int? _dragging;
  final _hovered = <int>{};
  final _highlighted = <int>{};

  bool get _enabled => widget.onChanged != null;
  double get _span => widget.max - widget.min;
  double get _step => widget.divisions == null ? _span / 100 : _span / widget.divisions!;

  List<double> get _values => [for (final v in widget.values) v.clamp(widget.min, widget.max)];

  String _format(double v) => widget.valueLabel?.call(v) ?? (widget.divisions == null ? v.toStringAsFixed(1) : '${v.round()}');

  double _snap(double v) {
    final clamped = v.clamp(widget.min, widget.max);
    if (widget.divisions == null) return clamped;
    return (widget.min + ((clamped - widget.min) / _step).round() * _step).clamp(widget.min, widget.max);
  }

  // Keeps thumb [i] between its neighbors so the thumbs never cross.
  double _bounded(int i, double v) {
    final values = _values;
    final low = i > 0 ? values[i - 1] : widget.min;
    final high = i < values.length - 1 ? values[i + 1] : widget.max;
    return _snap(v).clamp(low, high);
  }

  void _set(int i, double v, {bool end = false}) {
    if (!_enabled) return;
    final next = [..._values];
    next[i] = _bounded(i, v);
    if (next[i] != _values[i]) widget.onChanged!(next);
    if (end) widget.onChangeEnd?.call(next);
  }

  double _valueAt(double dx, double width) {
    final usable = (width - _thumb).clamp(1.0, double.infinity);
    final t = ((dx - _thumb / 2) / usable).clamp(0.0, 1.0);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return widget.min + (rtl ? 1 - t : t) * _span;
  }

  int _nearest(double v) {
    final values = _values;
    var best = 0;
    for (var i = 1; i < values.length; i++) {
      if ((values[i] - v).abs() < (values[best] - v).abs() || (values[i] - v).abs() == (values[best] - v).abs() && v > values[i]) best = i;
    }
    return best;
  }

  KeyEventResult _onKey(int i, KeyEvent event) {
    if (!_enabled || (event is! KeyDownEvent && event is! KeyRepeatEvent)) return KeyEventResult.ignored;
    final key = event.logicalKey;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final v = _values[i];
    final page = (_span / 10) < _step ? _step : (_span / 10);
    double? next;
    if (key == LogicalKeyboardKey.arrowUp || key == (rtl ? LogicalKeyboardKey.arrowLeft : LogicalKeyboardKey.arrowRight)) {
      next = v + _step;
    } else if (key == LogicalKeyboardKey.arrowDown || key == (rtl ? LogicalKeyboardKey.arrowRight : LogicalKeyboardKey.arrowLeft)) {
      next = v - _step;
    } else if (key == LogicalKeyboardKey.pageUp) {
      next = v + page;
    } else if (key == LogicalKeyboardKey.pageDown) {
      next = v - page;
    } else if (key == LogicalKeyboardKey.home) {
      next = widget.min;
    } else if (key == LogicalKeyboardKey.end) {
      next = widget.max;
    }
    if (next == null) return KeyEventResult.ignored;
    _set(i, next, end: true);
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.cb;
    final values = _values;
    final range = values.length > 1;
    final header = range ? '${_format(values[0])} – ${_format(values[1])}' : _format(values[0]);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.only(bottom: CbSpace.s100),
          child: Row(children: [
            if (widget.label != null)
              Expanded(child: Text(widget.label!, style: CbType.labelMedium.copyWith(color: _enabled ? c.contentPrimary : c.contentDisabled))),
            if (widget.label == null) const Spacer(),
            Text(header, style: CbType.tabular(CbType.labelMedium).copyWith(color: _enabled ? c.contentSecondary : c.contentDisabled)),
          ]),
        ),
      ),
      LayoutBuilder(builder: (context, box) {
        final width = box.maxWidth;
        final usable = width - _thumb;
        final rtl = Directionality.of(context) == TextDirection.rtl;
        double xOf(double v) {
          final t = (v - widget.min) / _span;
          return (rtl ? 1 - t : t) * usable;
        }

        final activeStart = range ? xOf(values[0]) : (rtl ? xOf(values[0]) : 0.0);
        final activeEnd = range ? xOf(values[1]) : (rtl ? usable : xOf(values[0]));
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: _enabled
              ? (d) {
                  final v = _valueAt(d.localPosition.dx, width);
                  _set(_nearest(v), v, end: true);
                }
              : null,
          onHorizontalDragStart: _enabled
              ? (d) {
                  final v = _valueAt(d.localPosition.dx, width);
                  setState(() => _dragging = _nearest(v));
                  _set(_dragging!, v);
                }
              : null,
          onHorizontalDragUpdate: _enabled
              ? (d) {
                  final i = _dragging;
                  if (i != null) _set(i, _valueAt(d.localPosition.dx, width));
                }
              : null,
          onHorizontalDragEnd: _enabled
              ? (_) {
                  final i = _dragging;
                  setState(() => _dragging = null);
                  if (i != null) widget.onChangeEnd?.call(_values);
                }
              : null,
          child: SizedBox(
            height: CbSize.touchTarget,
            child: Stack(clipBehavior: Clip.none, alignment: AlignmentDirectional.centerStart, children: [
              // Rail: `border-input`, so the unfilled part keeps 3:1 against the ground.
              Positioned(
                left: _thumb / 2,
                right: _thumb / 2,
                child: Container(
                  height: _trackHeight,
                  decoration: BoxDecoration(color: _enabled ? c.borderInput : c.borderSubtle, borderRadius: BorderRadius.circular(CbRadius.pill)),
                ),
              ),
              // Active part.
              Positioned(
                left: _thumb / 2 + activeStart,
                width: (activeEnd - activeStart).abs(),
                child: Container(
                  height: _trackHeight,
                  decoration: BoxDecoration(color: _enabled ? c.accent : c.contentDisabled, borderRadius: BorderRadius.circular(CbRadius.pill)),
                ),
              ),
              for (var i = 0; i < values.length; i++)
                Positioned(
                  left: xOf(values[i]) + _thumb / 2 - CbSize.touchTarget / 2,
                  child: _thumbFor(i, values),
                ),
            ]),
          ),
        );
      }),
    ]);
  }

  Widget _thumbFor(int i, List<double> values) {
    final c = context.cb;
    final v = values[i];
    final up = _bounded(i, v + _step);
    final down = _bounded(i, v - _step);
    final active = _hovered.contains(i) || _dragging == i;
    // The key handler sits above the thumb's focus node: key events travel up from the focused
    // node, never down.
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: (_, e) => _onKey(i, e),
      child: FocusableActionDetector(
        enabled: _enabled,
        mouseCursor: _enabled ? SystemMouseCursors.grab : SystemMouseCursors.basic,
        onShowHoverHighlight: (h) => setState(() => h ? _hovered.add(i) : _hovered.remove(i)),
        onShowFocusHighlight: (h) => setState(() => h ? _highlighted.add(i) : _highlighted.remove(i)),
        child: Semantics(
          container: true,
          slider: true,
          enabled: _enabled,
          label: widget.thumbLabels[i],
          value: _format(v),
          increasedValue: up != v ? _format(up) : null,
          decreasedValue: down != v ? _format(down) : null,
          onIncrease: _enabled && up != v ? () => _set(i, up, end: true) : null,
          onDecrease: _enabled && down != v ? () => _set(i, down, end: true) : null,
          child: SizedBox.square(
            dimension: CbSize.touchTarget,
            child: Center(
              child: CbFocusRing(
                visible: _highlighted.contains(i),
                child: AnimatedContainer(
                  duration: context.cbDuration(CbDuration.fast),
                  curve: CbEasing.standard,
                  width: _thumb,
                  height: _thumb,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _enabled ? c.backgroundPrimary : c.fieldFillDisabled,
                    border: Border.all(
                      color: _enabled ? c.accent : c.contentDisabled,
                      width: active ? CbStroke.thick + CbStroke.hairline : CbStroke.thick,
                    ),
                    boxShadow: _enabled ? context.cbShadows.s100 : null,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
