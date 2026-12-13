import 'package:flutter/material.dart';

import '../../foundation/interaction.dart';
import '../../foundation/locale.dart';
import '../../foundation/theme.dart';
import '../../foundation/tokens.dart';
import '../feedback/badge.dart';
import '../feedback/skeleton.dart';
import '../surfaces/card.dart';

/// How sure a border-wait projection is.
enum CbForecastConfidence {
  /// Several weeks of same-weekday history.
  high,

  /// A few weeks of history.
  medium,

  /// A week or two, or today's live trend only.
  low,

  /// No projection.
  none,
}

const _copyEstimate = CbCopy('Estimate', 'Estimación');
const _copyGoodTimes = CbCopy('Good times to cross', 'Buenos momentos para cruzar');

(CbCopy, CbTone, IconData) _confidence(CbForecastConfidence level) => switch (level) {
      CbForecastConfidence.high => (const CbCopy('High confidence', 'Confianza alta'), CbTone.positive, Icons.verified_rounded),
      CbForecastConfidence.medium => (const CbCopy('Medium confidence', 'Confianza media'), CbTone.info, Icons.info_rounded),
      CbForecastConfidence.low => (const CbCopy('Low confidence', 'Confianza baja'), CbTone.warning, Icons.schedule_rounded),
      CbForecastConfidence.none => (const CbCopy('No estimate yet', 'Sin estimación aún'), CbTone.neutral, Icons.help_outline_rounded),
    };

/// "Best time to cross": the day's advice for crossing the border back to the US, as a card.
///
/// It shows a [headline] ("Leave at 5:15 AM: about 15 min at San Ysidro"), a [detail] line, how sure
/// the estimate is ([confidence] and [basis]), [live] readings and [notes] such as holidays, the best [windows], the
/// guest's crossing type ([picker], usually a [CbCrossingTypePicker]) and a [chart] (usually a
/// [CbCrossingForecastChart]). Every number is labeled an estimate. While loading, or when there is
/// nothing to show, [message] replaces the advice and is announced.
///
/// The card only presents; the app fetches the forecast and builds the copy.
class CbBestTimeCard extends StatelessWidget {
  /// Creates the card.
  const CbBestTimeCard({
    super.key,
    required this.title,
    this.headline,
    this.detail,
    this.confidence = CbForecastConfidence.none,
    this.basis,
    this.live = const [],
    this.notes = const [],
    this.windows = const [],
    this.picker,
    this.chart,
    this.message,
  });

  /// Card title: "Best time to cross" / "Mejor hora para cruzar".
  final String title;

  /// The advice in one sentence, announced when it changes.
  final String? headline;

  /// A supporting line: "Includes an 18 min drive from a sample building."
  final String? detail;

  /// How sure the projection is; shown as a toned badge with an icon.
  final CbForecastConfidence confidence;

  /// What the projection rests on: "Based on 6 weeks of Thursdays."
  final String? basis;

  /// What the border shows right now, one per line with a live-sensor glyph, before [notes]:
  /// "Live now at San Ysidro: 50 min" / "En vivo en San Ysidro: 50 min".
  final List<String> live;

  /// Short calendar notes, one per line with a calendar glyph: holidays, events.
  final List<String> notes;

  /// The best windows, one per line: "San Ysidro 5:00–6:30 AM · 10–20 min".
  final List<String> windows;

  /// The crossing-type chooser shown under the title.
  final Widget? picker;

  /// The day's chart, shown last.
  final Widget? chart;

  /// Replaces the advice while loading or when there is no estimate: "Checking the border…".
  final String? message;

  @override
  Widget build(BuildContext context) {
    final c = context.cb;
    final lang = context.cbLang;
    final secondary = CbType.paragraphSmall.copyWith(color: c.contentSecondary);
    final (confidenceLabel, confidenceTone, confidenceIcon) = _confidence(confidence);
    final message = this.message;
    final headline = this.headline;
    final detail = this.detail;
    final basis = this.basis;
    final picker = this.picker;
    final chart = this.chart;

    return CbCard(
      padding: const EdgeInsets.all(CbSpace.s500),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        Wrap(spacing: CbSpace.s300, runSpacing: CbSpace.s200, crossAxisAlignment: WrapCrossAlignment.center, children: [
          Semantics(header: true, child: Text(title, style: CbType.headingMedium.copyWith(color: c.contentPrimary))),
          CbBadge.status(_copyEstimate.resolve(lang), icon: Icons.insights_rounded),
        ]),
        if (picker != null) ...[const SizedBox(height: CbSpace.s300), picker],
        const SizedBox(height: CbSpace.s400),
        if (message != null)
          Semantics(liveRegion: true, child: Text(message, style: secondary))
        else ...[
          if (headline != null) Semantics(liveRegion: true, child: Text(headline, style: CbType.headingSmall.copyWith(color: c.contentPrimary))),
          if (detail != null) ...[const SizedBox(height: CbSpace.s100), Text(detail, style: secondary)],
          const SizedBox(height: CbSpace.s300),
          Wrap(spacing: CbSpace.s200, runSpacing: CbSpace.s100, crossAxisAlignment: WrapCrossAlignment.center, children: [
            CbBadge.status(confidenceLabel.resolve(lang), tone: confidenceTone, icon: confidenceIcon),
            if (basis != null) Text(basis, style: secondary),
          ]),
          for (final (icon, note) in [for (final l in live) (Icons.sensors_rounded, l), for (final n in notes) (Icons.event_rounded, n)]) ...[
            const SizedBox(height: CbSpace.s200),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(icon, size: CbSize.iconSmall, color: c.contentSecondary),
              const SizedBox(width: CbSpace.s100),
              Expanded(child: Text(note, style: secondary)),
            ]),
          ],
          if (windows.isNotEmpty) ...[
            const SizedBox(height: CbSpace.s400),
            CbCaption(_copyGoodTimes.resolve(lang)),
            for (final line in windows)
              Padding(
                padding: const EdgeInsets.only(top: CbSpace.s100),
                child: Text(line, style: CbType.tabular(CbType.paragraphSmall).copyWith(color: c.contentPrimary)),
              ),
          ],
          if (chart != null) ...[const SizedBox(height: CbSpace.s400), chart],
        ],
      ]),
    );
  }
}

// Width of the placeholder bar while the one-line advice loads.
const double _lineSkeletonWidth = 220;

/// The one-line form of the advice for a booking summary or checkout reminder:
/// "Checkout Sun, Dec 7 · best to cross around 1:00 PM (estimate)". Announced when it changes;
/// shows a placeholder bar while [loading].
class CbBestTimeLine extends StatelessWidget {
  /// Creates the line.
  const CbBestTimeLine({super.key, required this.text, this.loading = false});

  /// The advice, or the reason there is none ("The estimate appears closer to the date.").
  final String text;

  /// Shows a placeholder bar instead of [text]; [text] is still spoken.
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final c = context.cb;
    final style = CbType.paragraphSmall.copyWith(color: c.contentPrimary);
    return Semantics(
      container: true,
      liveRegion: true,
      label: text,
      excludeSemantics: true,
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(Icons.schedule_rounded, size: CbSize.iconSmall, color: c.contentSecondary),
        const SizedBox(width: CbSpace.s200),
        Expanded(
          child: loading
              ? Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: CbSkeleton(width: _lineSkeletonWidth, height: style.fontSize ?? CbSize.iconSmall),
                )
              : Text(text, style: style),
        ),
      ]),
    );
  }
}
