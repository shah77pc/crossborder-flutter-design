import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../../foundation/theme.dart';
import '../../foundation/tokens.dart';

/// The shape a [CbSkeleton] stands in for.
enum CbSkeletonShape {
  /// A block: a photo, a card, a button. Rounded with `radius-200`.
  rect,

  /// An avatar or a round icon.
  circle,

  /// One or more lines of text; the last of several lines is shorter.
  text,
}

// Height of one placeholder text bar and the line it sits in (a paragraph-small line).
const double _barHeight = 12;
const double _lineHeight = 20;

// The last line of a paragraph placeholder covers this share of the width.
const double _lastLineShare = 0.6;

/// A quiet placeholder that holds the place of content while it loads: home photos, card titles,
/// border wait rows, the calendar grid.
///
/// Every skeleton on screen pulses together (`duration-pulse`, read from the frame clock, so
/// neighbours never drift apart) between `background-tertiary` and a lighter step of it. Under
/// reduced motion it stays still. Skeletons are hidden from screen readers; name the loading
/// region once with [semanticLabel] on one of them ("Loading homes" / "Cargando departamentos").
class CbSkeleton extends StatefulWidget {
  /// Creates a placeholder. [width] null fills the available width.
  const CbSkeleton({super.key, this.width, this.height, this.shape = CbSkeletonShape.rect, this.lines = 1, this.semanticLabel});

  /// Width; null stretches to the parent's width, which must then be bounded.
  final double? width;

  /// Height of a rect (defaults to `control-medium`, 48) or diameter of a circle (defaults to
  /// `space-1000`, 40, an avatar). Text lines use a paragraph line height.
  final double? height;

  /// What it stands in for.
  final CbSkeletonShape shape;

  /// Lines for [CbSkeletonShape.text].
  final int lines;

  /// Announces the loading region; null keeps the placeholder silent.
  final String? semanticLabel;

  @override
  State<CbSkeleton> createState() => _CbSkeletonState();
}

class _CbSkeletonState extends State<CbSkeleton> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_onTick);
  final _phase = ValueNotifier<double>(0);

  // The shared phase: every skeleton reads the same frame time stamp, so they pulse in step.
  void _onTick(Duration _) {
    final period = CbDuration.pulse.inMicroseconds;
    final now = SchedulerBinding.instance.currentFrameTimeStamp.inMicroseconds;
    _phase.value = (now % period) / period;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = context.cbReduceMotion;
    if (still && _ticker.isActive) {
      _ticker.stop();
      _phase.value = 0;
    } else if (!still && !_ticker.isActive) {
      _ticker.start();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _phase.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.cb;
    final base = c.backgroundTertiary;
    final light = Color.lerp(base, c.backgroundSecondary, 0.6)!;
    final painter = _SkeletonPainter(phase: _phase, base: base, light: light, shape: widget.shape, lines: widget.lines);
    final Widget box = switch (widget.shape) {
      CbSkeletonShape.rect => SizedBox(width: widget.width, height: widget.height ?? CbSize.controlMedium, child: CustomPaint(painter: painter, size: Size.infinite)),
      CbSkeletonShape.circle => SizedBox.square(dimension: widget.height ?? widget.width ?? CbSpace.s1000, child: CustomPaint(painter: painter, size: Size.infinite)),
      CbSkeletonShape.text => SizedBox(width: widget.width, height: _lineHeight * math.max(1, widget.lines), child: CustomPaint(painter: painter, size: Size.infinite)),
    };
    final label = widget.semanticLabel;
    if (label == null) return ExcludeSemantics(child: RepaintBoundary(child: box));
    return Semantics(container: true, label: label, excludeSemantics: true, child: RepaintBoundary(child: box));
  }
}

class _SkeletonPainter extends CustomPainter {
  _SkeletonPainter({required this.phase, required this.base, required this.light, required this.shape, required this.lines}) : super(repaint: phase);

  final ValueListenable<double> phase;
  final Color base;
  final Color light;
  final CbSkeletonShape shape;
  final int lines;

  @override
  void paint(Canvas canvas, Size size) {
    // A soft sine between the two steps: dwell at the base, swell to the light step and back.
    final t = (1 - math.cos(phase.value * 2 * math.pi)) / 2;
    final paint = Paint()..color = Color.lerp(base, light, t)!;
    switch (shape) {
      case CbSkeletonShape.rect:
        canvas.drawRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(CbRadius.r200)), paint);
      case CbSkeletonShape.circle:
        canvas.drawOval(Offset.zero & size, paint);
      case CbSkeletonShape.text:
        final n = math.max(1, lines);
        for (var i = 0; i < n; i++) {
          final width = n > 1 && i == n - 1 ? size.width * _lastLineShare : size.width;
          final top = i * _lineHeight + (_lineHeight - _barHeight) / 2;
          canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(0, top, width, _barHeight), const Radius.circular(CbRadius.r100)), paint);
        }
    }
  }

  @override
  bool shouldRepaint(_SkeletonPainter old) => old.base != base || old.light != light || old.shape != shape || old.lines != lines;
}
