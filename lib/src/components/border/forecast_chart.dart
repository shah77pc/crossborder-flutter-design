import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/format.dart';
import '../../foundation/interaction.dart';
import '../../foundation/locale.dart';
import '../../foundation/theme.dart';
import '../../foundation/tokens.dart';

/// One slot of a projected day at a crossing: the projected wait and its likely range, in minutes.
/// A slot without [wait] has no projection and draws nothing.
@immutable
class CbForecastSlot {
  /// Creates a slot.
  const CbForecastSlot({this.wait, this.low, this.high});

  /// Projected wait in minutes.
  final int? wait;

  /// Low end of the likely range; [wait] when null.
  final int? low;

  /// High end of the likely range; [wait] when null.
  final int? high;
}

// Height of the bar area.
const double _chartHeight = 88;

// Share of a slot's width its bar fills; the rest is the gap between bars.
const double _barFill = 0.72;

// Opacity of the best slot's likely-range part above its solid low end; other bars draw their
// range in `border-input`, which keeps 3:1 against the ground.
const double _rangeOpacity = 0.55;

// The axis scale rounds up to whole quarter hours.
const int _scaleStep = 15;

// Slots one Page Up / Page Down jumps: an hour of 15-minute slots.
const int _pageSlots = 4;

// Hours labeled under the axis.
const List<int> _axisHours = [0, 6, 12, 18];

const _copyHint = CbCopy('Use the arrow keys to explore the day', 'Usa las flechas para recorrer el día');
const _copyNoProjection = CbCopy('no estimate', 'sin estimación');

/// The projected day at one border crossing as range bars: solid up to the low end of the likely
/// wait, lighter up to its high end, with a tick at the projected wait. The best slot is brass and
/// the current slot a hairline.
///
/// Screen readers hear one [summary] instead of every bar. Keyboard users can still explore: the
/// chart is one tab stop, and Left/Right step a slot, Page Up/Page Down an hour, Home/End the ends
/// of the day; each step shows and announces a readout ("2:15 PM · 35 min (25–45 min)"). Hovering
/// or tapping a bar shows the same readout.
class CbCrossingForecastChart extends StatefulWidget {
  /// Creates the chart.
  const CbCrossingForecastChart({
    super.key,
    required this.slots,
    required this.summary,
    this.bestSlot,
    this.nowSlot,
    this.title,
    this.onSlotFocused,
  });

  /// Equal slots covering midnight to midnight, e.g. 96 slots of 15 minutes.
  final List<CbForecastSlot> slots;

  /// The spoken summary: "San Ysidro: lowest around 5 AM, about 10 min; highest around 2 PM,
  /// about 70 min (estimate)."
  final String summary;

  /// Index of the slot to highlight in brass, usually the best time to cross.
  final int? bestSlot;

  /// Index of the current slot, drawn as a hairline (today only).
  final int? nowSlot;

  /// Caption before the scale, usually the crossing name: "San Ysidro".
  final String? title;

  /// Called with the explored slot as the keyboard, pointer or touch moves, and with null when
  /// exploring ends.
  final ValueChanged<int?>? onSlotFocused;

  @override
  State<CbCrossingForecastChart> createState() => _CbCrossingForecastChartState();
}

class _CbCrossingForecastChartState extends State<CbCrossingForecastChart> {
  final FocusNode _focus = FocusNode(debugLabel: 'CbCrossingForecastChart');
  int? _cursor;
  bool _focused = false;

  int get _count => widget.slots.length;

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  int get _slotMinutes => _count == 0 ? 0 : (24 * 60) ~/ _count;

  // Where keyboard exploring starts: now, else the best slot, else the first projected slot.
  int _startSlot() {
    for (final i in [widget.nowSlot, widget.bestSlot]) {
      if (i != null && i >= 0 && i < _count) return i;
    }
    final first = widget.slots.indexWhere((s) => s.wait != null);
    return first < 0 ? 0 : first;
  }

  void _move(int? slot, {bool announce = false}) {
    final next = slot?.clamp(0, _count - 1);
    if (next == _cursor) return;
    setState(() => _cursor = next);
    widget.onSlotFocused?.call(next);
    if (announce && next != null) cbAnnounce(context, _readout(context.cbLang, next));
  }

  String _time(CbLang lang, int slot) {
    final minutes = slot * _slotMinutes;
    return CbFormat.time(lang, DateTime(2000, 1, 1, minutes ~/ 60, minutes % 60));
  }

  String _readout(CbLang lang, int slot) {
    final s = widget.slots[slot];
    final wait = s.wait;
    if (wait == null) return '${_time(lang, slot)} · ${_copyNoProjection.resolve(lang)}';
    final low = s.low ?? wait;
    final high = s.high ?? wait;
    final range = low == high ? '' : ' ($low–${CbFormat.minutes(lang, Duration(minutes: high))})';
    return '${_time(lang, slot)} · ${CbFormat.minutes(lang, Duration(minutes: wait))}$range';
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (_count == 0 || (event is! KeyDownEvent && event is! KeyRepeatEvent)) return KeyEventResult.ignored;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final current = _cursor ?? _startSlot();
    final key = event.logicalKey;
    int? next;
    if (key == LogicalKeyboardKey.arrowRight) {
      next = current + (rtl ? -1 : 1);
    } else if (key == LogicalKeyboardKey.arrowLeft) {
      next = current + (rtl ? 1 : -1);
    } else if (key == LogicalKeyboardKey.pageDown) {
      next = current + _pageSlots;
    } else if (key == LogicalKeyboardKey.pageUp) {
      next = current - _pageSlots;
    } else if (key == LogicalKeyboardKey.home) {
      next = 0;
    } else if (key == LogicalKeyboardKey.end) {
      next = _count - 1;
    }
    if (next == null) return KeyEventResult.ignored;
    // The first key press shows where exploring starts before moving from it.
    _move(_cursor == null ? current : next, announce: true);
    return KeyEventResult.handled;
  }

  int? _slotAt(Offset local, double width) {
    if (_count == 0 || width <= 0) return null;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final x = rtl ? width - local.dx : local.dx;
    return (x / width * _count).floor().clamp(0, _count - 1);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.cb;
    final lang = context.cbLang;
    final label = CbType.paragraphXsmall.copyWith(color: c.contentSecondary);
    final top = widget.slots.fold<int>(0, (m, s) {
      final high = s.high ?? s.wait ?? 0;
      return high > m ? high : m;
    });
    final scale = top <= 0 ? _scaleStep : ((top + _scaleStep - 1) ~/ _scaleStep) * _scaleStep;
    final cursor = _cursor;
    final scaleText = CbCopy('scale 0–$scale min', 'escala 0–$scale min').resolve(lang);
    final caption = cursor != null ? _readout(lang, cursor) : [?widget.title, scaleText].join(' · ');

    return Semantics(
      container: true,
      label: widget.summary,
      hint: _copyHint.resolve(lang),
      focusable: true,
      focused: _focused,
      child: Focus(
        focusNode: _focus,
        onKeyEvent: _onKey,
        onFocusChange: (focused) {
          setState(() => _focused = focused);
          if (!focused) _move(null);
        },
        child: ExcludeSemantics(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
            Text(
              caption,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: cursor != null ? CbType.tabular(CbType.labelSmall).copyWith(color: c.contentPrimary) : label,
            ),
            const SizedBox(height: CbSpace.s100),
            CbFocusRing(
              visible: _focused,
              borderRadius: BorderRadius.circular(CbRadius.r100),
              child: SizedBox(
                height: _chartHeight,
                child: LayoutBuilder(builder: (context, box) {
                  return MouseRegion(
                    onHover: (e) => _move(_slotAt(e.localPosition, box.maxWidth)),
                    onExit: (_) {
                      if (!_focused) _move(null);
                    },
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapDown: (d) => _move(_slotAt(d.localPosition, box.maxWidth)),
                      onHorizontalDragUpdate: (d) => _move(_slotAt(d.localPosition, box.maxWidth)),
                      child: CustomPaint(
                        size: Size(box.maxWidth, _chartHeight),
                        painter: _ForecastPainter(
                          slots: widget.slots,
                          scale: scale,
                          best: widget.bestSlot,
                          now: widget.nowSlot,
                          cursor: cursor,
                          rtl: Directionality.of(context) == TextDirection.rtl,
                          bar: c.contentTertiary,
                          range: c.borderInput,
                          mark: c.contentPrimary,
                          highlight: c.brass,
                          hairline: c.contentSecondary,
                          baseline: c.borderOpaque,
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
            const SizedBox(height: CbSpace.s100),
            Row(children: [
              for (final hour in _axisHours)
                Expanded(child: Text(_time(lang, hour * 60 ~/ (_slotMinutes == 0 ? 1 : _slotMinutes)), style: label)),
            ]),
          ]),
        ),
      ),
    );
  }
}

class _ForecastPainter extends CustomPainter {
  _ForecastPainter({
    required this.slots,
    required this.scale,
    required this.best,
    required this.now,
    required this.cursor,
    required this.rtl,
    required this.bar,
    required this.range,
    required this.mark,
    required this.highlight,
    required this.hairline,
    required this.baseline,
  });

  final List<CbForecastSlot> slots;
  final int scale;
  final int? best;
  final int? now;
  final int? cursor;
  final bool rtl;
  final Color bar;
  final Color range;
  final Color mark;
  final Color highlight;
  final Color hairline;
  final Color baseline;

  @override
  void paint(Canvas canvas, Size size) {
    if (slots.isEmpty) return;
    final step = size.width / slots.length;
    final barWidth = step * _barFill;
    double y(int minutes) => size.height - (minutes / scale).clamp(0.0, 1.0) * size.height;
    double left(int i) => (rtl ? slots.length - 1 - i : i) * step + (step - barWidth) / 2;

    for (var i = 0; i < slots.length; i++) {
      final slot = slots[i];
      final wait = slot.wait;
      if (wait == null) continue;
      final color = i == best ? highlight : (i == cursor ? mark : bar);
      final x = left(i);
      final lowY = y(slot.low ?? wait);
      final highY = y(slot.high ?? wait);
      final waitY = y(wait);
      canvas.drawRect(Rect.fromLTRB(x, lowY, x + barWidth, size.height), Paint()..color = color);
      canvas.drawRect(Rect.fromLTRB(x, highY, x + barWidth, lowY), Paint()..color = i == best ? highlight.withValues(alpha: _rangeOpacity) : range);
      canvas.drawRect(
        Rect.fromLTRB(x, waitY - CbStroke.hairline, x + barWidth, waitY + CbStroke.hairline),
        Paint()..color = i == best ? highlight : mark,
      );
    }

    final line = Paint()
      ..color = baseline
      ..strokeWidth = CbStroke.hairline;
    canvas.drawLine(Offset(0, size.height - CbStroke.hairline / 2), Offset(size.width, size.height - CbStroke.hairline / 2), line);

    void vertical(int? i, Color color) {
      if (i == null || i < 0 || i >= slots.length) return;
      final x = left(i) + barWidth / 2;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), Paint()
        ..color = color
        ..strokeWidth = CbStroke.hairline);
    }

    vertical(now, hairline);
    vertical(cursor, mark);
  }

  @override
  bool shouldRepaint(_ForecastPainter old) =>
      old.slots != slots ||
      old.scale != scale ||
      old.best != best ||
      old.now != now ||
      old.cursor != cursor ||
      old.rtl != rtl ||
      old.bar != bar ||
      old.range != range ||
      old.mark != mark ||
      old.highlight != highlight ||
      old.hairline != hairline ||
      old.baseline != baseline;
}
