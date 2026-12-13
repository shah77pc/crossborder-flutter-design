import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../foundation/interaction.dart';
import '../../foundation/locale.dart';
import '../../foundation/theme.dart';
import '../../foundation/tokens.dart';

/// The "Loading"/"Cargando" label spinners and indeterminate bars announce by default.
const CbCopy _loadingCopy = CbCopy('Loading', 'Cargando');

// Track thickness of the progress bar; no stroke token is this thick.
const double _barThickness = 4;

// The indeterminate segment covers this share of the track.
const double _segmentShare = 0.36;

/// A thin horizontal bar that shows how far a task has come: payment confirmations, a photo
/// upload, the steps of a booking. With [value] null it is indeterminate and a segment sweeps the
/// track (`duration-shimmer`, linear); under reduced motion the segment holds still mid-track.
///
/// The bar announces itself as a progress indicator with its percentage ("40%") or [valueLabel]
/// ("1 of 3 confirmations" / "1 de 3 confirmaciones").
class CbProgressBar extends StatefulWidget {
  /// Creates a progress bar; [value] from 0 to 1, or null for indeterminate.
  const CbProgressBar({super.key, this.value, this.label, this.valueLabel, this.tone = CbTone.accent});

  /// Done share, 0 to 1; null while the total is unknown.
  final double? value;

  /// Visible label above the bar: "Waiting for the network" / "Esperando a la red".
  final String? label;

  /// Visible and spoken value at the label's end; defaults to the percentage.
  final String? valueLabel;

  /// Fill color family: accent (ink) by default, positive once complete, warning when slow.
  final CbTone tone;

  @override
  State<CbProgressBar> createState() => _CbProgressBarState();
}

class _CbProgressBarState extends State<CbProgressBar> with SingleTickerProviderStateMixin {
  late final AnimationController _sweep = AnimationController(vsync: this, duration: CbDuration.shimmer);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncSweep();
  }

  @override
  void didUpdateWidget(CbProgressBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncSweep();
  }

  void _syncSweep() {
    final run = widget.value == null && !context.cbReduceMotion;
    if (run && !_sweep.isAnimating) {
      _sweep.repeat();
    } else if (!run) {
      // Holds the segment still in the middle of the track, so an indeterminate bar never reads as
      // empty under reduced motion.
      _sweep
        ..stop()
        ..value = 0.5;
    }
  }

  @override
  void dispose() {
    _sweep.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.cb;
    final fill = cbToneColors(context, widget.tone).solid;
    final value = widget.value?.clamp(0.0, 1.0);
    final percent = value == null ? null : '${(value * 100).round()}%';
    final shown = widget.valueLabel ?? percent;
    final bar = SizedBox(
      height: _barThickness,
      child: value == null
          ? CustomPaint(painter: _SweepPainter(progress: _sweep, track: c.backgroundTertiary, fill: fill), size: Size.infinite)
          : TweenAnimationBuilder<double>(
              tween: Tween(end: value),
              duration: context.cbDuration(CbDuration.moderate),
              curve: CbEasing.standard,
              builder: (context, v, _) => CustomPaint(painter: _FillPainter(value: v, track: c.backgroundTertiary, fill: fill), size: Size.infinite),
            ),
    );
    return Semantics(
      container: true,
      label: [?widget.label, if (value == null) _loadingCopy.of(context)].join(', '),
      value: shown,
      excludeSemantics: true,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        if (widget.label != null || (shown != null && widget.valueLabel != null)) ...[
          Row(children: [
            if (widget.label != null) Expanded(child: Text(widget.label!, style: CbType.labelSmall.copyWith(color: c.contentPrimary))) else const Spacer(),
            if (shown != null) Text(shown, style: CbType.tabular(CbType.paragraphXsmall).copyWith(color: c.contentSecondary)),
          ]),
          const SizedBox(height: CbSpace.s200),
        ],
        bar,
      ]),
    );
  }
}

class _FillPainter extends CustomPainter {
  _FillPainter({required this.value, required this.track, required this.fill});

  final double value;
  final Color track;
  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Radius.circular(size.height / 2);
    canvas.drawRRect(RRect.fromRectAndRadius(Offset.zero & size, r), Paint()..color = track);
    if (value <= 0) return;
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, size.width * value, size.height), r), Paint()..color = fill);
  }

  @override
  bool shouldRepaint(_FillPainter old) => old.value != value || old.track != track || old.fill != fill;
}

class _SweepPainter extends CustomPainter {
  _SweepPainter({required this.progress, required this.track, required this.fill}) : super(repaint: progress);

  final Animation<double> progress;
  final Color track;
  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Radius.circular(size.height / 2);
    final whole = Offset.zero & size;
    canvas.drawRRect(RRect.fromRectAndRadius(whole, r), Paint()..color = track);
    final segment = size.width * _segmentShare;
    // Travels from fully off the start edge to fully off the end edge; clipped to the track.
    final left = -segment + (size.width + segment) * progress.value;
    canvas
      ..save()
      ..clipRRect(RRect.fromRectAndRadius(whole, r))
      ..drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(left, 0, segment, size.height), r), Paint()..color = fill)
      ..restore();
  }

  @override
  bool shouldRepaint(_SweepPainter old) => old.track != track || old.fill != fill;
}

/// Sizes of [CbSpinner].
enum CbSpinnerSize {
  /// 16px: inside buttons and dense rows.
  small,

  /// 24px: inline with text, inside fields.
  medium,

  /// 40px: a region that is loading on its own.
  large,
}

/// A small spinning arc for waits too short or too vague for a bar: sending a message, checking
/// availability, loading a panel. It turns once per `duration-shimmer`; under reduced motion it
/// shows a still arc. It announces "Loading"/"Cargando" unless [semanticLabel] says more.
class CbSpinner extends StatefulWidget {
  /// Creates a spinner.
  const CbSpinner({super.key, this.size = CbSpinnerSize.medium, this.semanticLabel, this.color});

  /// Diameter step.
  final CbSpinnerSize size;

  /// Spoken label: "Checking availability" / "Consultando disponibilidad".
  final String? semanticLabel;

  /// Arc color; defaults to `content-primary` (pass the label color inside a button).
  final Color? color;

  @override
  State<CbSpinner> createState() => _CbSpinnerState();
}

class _CbSpinnerState extends State<CbSpinner> with SingleTickerProviderStateMixin {
  late final AnimationController _turn = AnimationController(vsync: this, duration: CbDuration.shimmer);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (context.cbReduceMotion) {
      _turn.stop();
    } else if (!_turn.isAnimating) {
      _turn.repeat();
    }
  }

  @override
  void dispose() {
    _turn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.cb;
    final d = switch (widget.size) {
      CbSpinnerSize.small => CbSize.iconSmall,
      CbSpinnerSize.medium => CbSize.iconLarge,
      CbSpinnerSize.large => CbSpace.s1000,
    };
    final stroke = widget.size == CbSpinnerSize.large ? CbStroke.thick * 1.5 : CbStroke.thick;
    return Semantics(
      container: true,
      label: widget.semanticLabel ?? _loadingCopy.of(context),
      excludeSemantics: true,
      // Its own layer: the arc repaints every frame without repainting the page around it.
      child: RepaintBoundary(
        child: SizedBox.square(
          dimension: d,
          child: CustomPaint(painter: _ArcPainter(turn: _turn, color: widget.color ?? c.contentPrimary, track: c.backgroundTertiary, stroke: stroke)),
        ),
      ),
    );
  }
}

class _ArcPainter extends CustomPainter {
  _ArcPainter({required this.turn, required this.color, required this.track, required this.stroke}) : super(repaint: turn);

  final Animation<double> turn;
  final Color color;
  final Color track;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(stroke / 2);
    canvas.drawOval(rect, Paint()
      ..color = track
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke);
    final start = turn.value * 2 * math.pi - math.pi / 2;
    canvas.drawArc(rect, start, math.pi * 0.6, false, Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round);
  }

  @override
  bool shouldRepaint(_ArcPainter old) => old.color != color || old.track != track || old.stroke != stroke;
}
