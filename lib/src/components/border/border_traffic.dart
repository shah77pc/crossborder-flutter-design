import 'package:flutter/material.dart';

import '../../foundation/locale.dart';
import '../../foundation/theme.dart';
import '../../foundation/tokens.dart';

/// Expected northbound border traffic on a day, rated against recent daily peaks.
enum CbTrafficLevel {
  /// In the lowest third of recent daily peaks.
  low,

  /// In the middle third.
  moderate,

  /// In the highest third.
  high,

  /// Not enough history, or a holiday. Nothing is drawn.
  unknown,
}

const _levelNames = {
  CbTrafficLevel.low: CbCopy('low', 'bajo'),
  CbTrafficLevel.moderate: CbCopy('moderate', 'moderado'),
  CbTrafficLevel.high: CbCopy('high', 'alto'),
};

/// The spoken phrase for a day with [level], for appending to a calendar day's label:
/// "border traffic expected low" / "tráfico en la frontera previsto bajo". Null for
/// [CbTrafficLevel.unknown].
String? cbTrafficLabel(CbLang lang, CbTrafficLevel level) {
  final name = _levelNames[level]?.resolve(lang);
  if (name == null) return null;
  return CbCopy('border traffic expected $name', 'tráfico en la frontera previsto $name').resolve(lang);
}

// The mark fits the 4px strip under a 36px day circle in a 44px calendar row.
const double _markWidth = 11;
const double _markHeight = 4;

// Width of one step and the heights of the three steps, rising like a signal gauge.
const double _stepWidth = 3;
const List<double> _stepHeights = [2, 3, 4];

// Steps are nearly square; a hint of rounding keeps them from shimmering when scaled.
const double _stepRadius = 0.5;

/// A tiny three-step gauge for a calendar day cell: one, two or three filled steps for low,
/// moderate and high border traffic, so the level never relies on color alone. Draws nothing for
/// [CbTrafficLevel.unknown]. Purely visual: the day's spoken label carries the level (see
/// [cbTrafficLabel]).
class CbBorderTrafficMark extends StatelessWidget {
  /// Creates the mark for [level].
  const CbBorderTrafficMark(this.level, {super.key});

  /// The level to show.
  final CbTrafficLevel level;

  /// Width of the mark, in logical pixels.
  static const double width = _markWidth;

  /// Height of the mark (its tallest step), in logical pixels.
  static const double height = _markHeight;

  @override
  Widget build(BuildContext context) {
    if (level == CbTrafficLevel.unknown) return const SizedBox.shrink();
    final c = context.cb;
    final filled = level.index + 1;
    return ExcludeSemantics(
      child: SizedBox(
        width: _markWidth,
        height: _markHeight,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (var i = 0; i < _stepHeights.length; i++)
              Container(
                width: _stepWidth,
                height: _stepHeights[i],
                decoration: BoxDecoration(
                  color: i < filled ? c.contentSecondary : c.borderOpaque,
                  borderRadius: BorderRadius.circular(_stepRadius),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The one-line key for [CbBorderTrafficMark]: "Border traffic: low · moderate · high (estimate)",
/// each level with its gauge. While history is still building up ([filling]) it says the outlook
/// fills in instead. Read as one sentence by screen readers.
class CbBorderTrafficLegend extends StatelessWidget {
  /// Creates the legend.
  const CbBorderTrafficLegend({super.key, this.filling = false});

  /// True while too little history exists to rate days; shows the "fills in" note instead.
  final bool filling;

  @override
  Widget build(BuildContext context) {
    final c = context.cb;
    final lang = context.cbLang;
    final style = CbType.paragraphXsmall.copyWith(color: c.contentSecondary);
    if (filling) {
      return Text(
        const CbCopy(
          'Border traffic outlook fills in as data builds up (estimate).',
          'El pronóstico del tráfico en la frontera se completa conforme se acumulan datos (estimación).',
        ).resolve(lang),
        style: style,
      );
    }
    const lead = CbCopy('Border traffic:', 'Tráfico en la frontera:');
    const estimate = CbCopy('(estimate)', '(estimación)');
    const levels = [CbTrafficLevel.low, CbTrafficLevel.moderate, CbTrafficLevel.high];
    final names = [for (final l in levels) _levelNames[l]!.resolve(lang)];
    return Semantics(
      container: true,
      label: '${lead.resolve(lang)} ${names.join(', ')} ${estimate.resolve(lang)}',
      excludeSemantics: true,
      child: Wrap(
        spacing: CbSpace.s200,
        runSpacing: CbSpace.s100,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(lead.resolve(lang), style: style),
          for (var i = 0; i < levels.length; i++)
            Row(mainAxisSize: MainAxisSize.min, children: [
              CbBorderTrafficMark(levels[i]),
              const SizedBox(width: CbSpace.s100),
              Text(names[i], style: style),
            ]),
          Text(estimate.resolve(lang), style: style),
        ],
      ),
    );
  }
}
