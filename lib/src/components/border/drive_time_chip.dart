import 'package:flutter/material.dart';

import '../../foundation/format.dart';
import '../../foundation/interaction.dart';
import '../../foundation/locale.dart';
import '../../foundation/theme.dart';
import '../../foundation/tokens.dart';

const _copyLive = CbCopy('live traffic', 'tráfico en vivo');

/// The drive to the border as a small non-interactive pill: a car glyph and "18 min to San Ysidro"
/// / "18 min a San Ysidro", with "live traffic" / "tráfico en vivo" when the time reflects current
/// traffic. The spoken label spells the time out and adds where the drive starts ([from]).
class CbDriveTimeChip extends StatelessWidget {
  /// Creates the pill.
  const CbDriveTimeChip({super.key, required this.drive, this.from, this.to, this.live = false});

  /// The drive time.
  final Duration drive;

  /// Where the drive starts, spoken only: "a sample building".
  final String? from;

  /// The crossing: "San Ysidro".
  final String? to;

  /// The time reflects current traffic.
  final bool live;

  @override
  Widget build(BuildContext context) {
    final c = context.cb;
    final lang = context.cbLang;
    final minutes = CbFormat.minutes(lang, drive);
    final spokenMinutes = CbFormat.minutes(lang, drive, long: true);
    final to = this.to;
    final from = this.from;
    final text = to == null ? CbCopy('$minutes drive', '$minutes en auto').resolve(lang) : CbCopy('$minutes to $to', '$minutes a $to').resolve(lang);
    final spoken = [
      CbCopy('$spokenMinutes drive', '$spokenMinutes en auto').resolve(lang),
      if (from != null) CbCopy('from $from', 'desde $from').resolve(lang),
      if (to != null) CbCopy('to $to', 'a $to').resolve(lang),
      if (live) _copyLive.resolve(lang),
    ].join(' ');
    return Semantics(
      container: true,
      label: spoken,
      excludeSemantics: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: CbSize.controlXsmall),
        padding: const EdgeInsetsDirectional.only(start: CbSpace.s200, end: CbSpace.s300),
        decoration: BoxDecoration(color: c.backgroundTertiary, borderRadius: BorderRadius.circular(CbRadius.pill)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.directions_car_rounded, size: CbSize.iconSmall, color: c.contentSecondary),
          const SizedBox(width: CbSpace.s100),
          Flexible(child: Text(text, style: CbType.tabular(CbType.labelSmall).copyWith(color: c.contentPrimary))),
          if (live) ...[
            const SizedBox(width: CbSpace.s200),
            Icon(Icons.sensors_rounded, size: CbSize.iconSmall, color: cbToneColors(context, CbTone.positive).foreground),
            const SizedBox(width: CbSpace.s100),
            Text(_copyLive.resolve(lang), style: CbType.paragraphXsmall.copyWith(color: c.contentSecondary)),
          ],
        ]),
      ),
    );
  }
}
