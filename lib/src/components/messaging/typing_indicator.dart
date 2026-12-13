import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../foundation/locale.dart';
import '../../foundation/theme.dart';
import '../../foundation/tokens.dart';
import '../surfaces/divider.dart';

// Dot diameter and the bubble's height around the dots.
const double _dot = 6;
const double _bubbleHeight = 32;

// Lowest opacity a dot fades to in its wave, and the phase offset between neighbors (a third of
// the cycle each).
const double _dim = 0.3;
const double _phaseStep = 1 / 3;

/// Three dots in a bubble that say the other side is writing. The dots fade in a wave over
/// `duration-pulse`; under reduced motion they hold still. Announced once, politely, when shown:
/// "CrossBorder team is typing" / "El equipo CrossBorder está escribiendo".
class CbTypingIndicator extends StatefulWidget {
  /// Creates the indicator.
  const CbTypingIndicator({super.key, this.semanticLabel});

  /// Who is typing, spoken when the indicator appears; defaults to "Typing…" / "Escribiendo…".
  final String? semanticLabel;

  @override
  State<CbTypingIndicator> createState() => _CbTypingIndicatorState();
}

class _CbTypingIndicatorState extends State<CbTypingIndicator> with SingleTickerProviderStateMixin {
  late final AnimationController _wave = AnimationController(vsync: this, duration: CbDuration.pulse);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (context.cbReduceMotion) {
      _wave.stop();
      _wave.value = 0;
    } else if (!_wave.isAnimating) {
      _wave.repeat();
    }
  }

  @override
  void dispose() {
    _wave.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.cb;
    final label = widget.semanticLabel ?? const CbCopy('Typing…', 'Escribiendo…').of(context);
    return Semantics(
      container: true,
      liveRegion: true,
      label: label,
      excludeSemantics: true,
      child: Container(
        height: _bubbleHeight,
        padding: const EdgeInsets.symmetric(horizontal: CbSpace.s300),
        decoration: BoxDecoration(
          color: c.backgroundTertiary,
          borderRadius: const BorderRadiusDirectional.only(
            topStart: Radius.circular(CbRadius.r300),
            topEnd: Radius.circular(CbRadius.r300),
            bottomStart: Radius.circular(CbRadius.r100),
            bottomEnd: Radius.circular(CbRadius.r300),
          ),
        ),
        child: AnimatedBuilder(
          animation: _wave,
          builder: (context, _) => Row(mainAxisSize: MainAxisSize.min, children: [
            for (var i = 0; i < 3; i++) ...[
              if (i > 0) const SizedBox(width: CbSpace.s100),
              Opacity(
                opacity: _opacity(i),
                child: Container(width: _dot, height: _dot, decoration: BoxDecoration(color: c.contentSecondary, shape: BoxShape.circle)),
              ),
            ],
          ]),
        ),
      ),
    );
  }

  double _opacity(int i) {
    if (!_wave.isAnimating) return 1;
    final t = (_wave.value - i * _phaseStep) % 1;
    return _dim + (1 - _dim) * (0.5 + 0.5 * math.cos(t * 2 * math.pi));
  }
}

/// A day separator in a conversation: a centered "Today" / "Hoy", "Yesterday" / "Ayer" or
/// "Wed, Nov 12" / "mié 12 nov" on a hairline. Announced as a heading so screen-reader users can
/// jump between days.
class CbChatDayDivider extends StatelessWidget {
  /// Creates a separator with [label]; build it with `CbFormat.dayLabel`.
  const CbChatDayDivider({super.key, required this.label});

  /// The day.
  final String label;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: CbSpace.s300),
        child: Semantics(header: true, child: CbDivider(label: label)),
      );
}
