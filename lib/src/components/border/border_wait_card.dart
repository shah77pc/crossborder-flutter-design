import 'package:flutter/material.dart';

import '../../foundation/format.dart';
import '../../foundation/interaction.dart';
import '../../foundation/locale.dart';
import '../../foundation/theme.dart';
import '../../foundation/tokens.dart';
import '../feedback/badge.dart';
import '../feedback/skeleton.dart';
import '../surfaces/card.dart';
import '../surfaces/divider.dart';

/// What a lane group at a crossing reports.
enum CbLaneState {
  /// Open, with a wait in [CbLaneWait.minutes].
  open,

  /// The lanes (or the whole crossing) are closed.
  closed,

  /// The border agency has not posted this lane's time yet.
  pending,

  /// The lane type is not offered at this crossing right now.
  unavailable,

  /// The wait could not be read.
  unknown,
}

/// Whether a crossing is open.
enum CbCrossingStatus {
  /// Open.
  open,

  /// Closed.
  closed,

  /// Not reported.
  unknown,
}

/// One lane group at a crossing, e.g. San Ysidro, cars, Ready Lane.
@immutable
class CbLaneWait {
  /// Creates a lane.
  const CbLaneWait({required this.name, this.state = CbLaneState.open, this.minutes, this.lanesOpen, this.reportedAt});

  /// Lane name. "SENTRI" and "Ready Lane" are program names and stay the same in Spanish;
  /// "General" / "General".
  final String name;

  /// What the lane reports.
  final CbLaneState state;

  /// The wait in minutes when [state] is open. An open lane without minutes reads as unknown.
  final int? minutes;

  /// Lanes open, when reported.
  final int? lanesOpen;

  /// Local time officers reported the wait; only the time of day is shown.
  final DateTime? reportedAt;
}

/// A titled set of lanes on a [CbBorderWaitCard]: "By car" with General, Ready Lane and SENTRI.
@immutable
class CbLaneGroup {
  /// Creates a group.
  const CbLaneGroup({required this.title, this.icon, required this.lanes});

  /// Group title in sentence case: "By car" / "En auto", "On foot" / "A pie".
  final String title;

  /// Optional 16px glyph before the title, e.g. `Icons.directions_car_rounded`.
  final IconData? icon;

  /// The lanes, in the order the border agency lists them.
  final List<CbLaneWait> lanes;
}

// A lane row is at least this tall so rows line up whatever the value shows (touch-target sized).
const double _rowMinHeight = 48;

const _copyLanesOne = CbCopy('1 lane', '1 carril');
const _copyClosed = CbCopy('Closed', 'Cerrado');
const _copyPending = CbCopy('Update pending', 'Actualización pendiente');
const _copyUnavailable = CbCopy('Not offered now', 'No disponible ahora');
const _copyUnknown = CbCopy('No data', 'Sin datos');

String _lanes(CbLang lang, int n) => n == 1 ? _copyLanesOne.resolve(lang) : CbCopy('$n lanes', '$n carriles').resolve(lang);

String _lanesSpoken(CbLang lang, int n) =>
    n == 1 ? const CbCopy('1 lane open', '1 carril abierto').resolve(lang) : CbCopy('$n lanes open', '$n carriles abiertos').resolve(lang);

String _reported(CbLang lang, DateTime at) {
  final time = CbFormat.time(lang, at);
  return CbCopy('reported $time', 'reportado $time').resolve(lang);
}

String _stateText(CbLang lang, CbLaneState state) => switch (state) {
      CbLaneState.closed => _copyClosed.resolve(lang),
      CbLaneState.pending => _copyPending.resolve(lang),
      CbLaneState.unavailable => _copyUnavailable.resolve(lang),
      CbLaneState.open || CbLaneState.unknown => _copyUnknown.resolve(lang),
    };

/// One lane and its wait: the lane name at the start, the wait at the end ("25 min" over
/// "3 lanes · reported 10:00 AM"), or the lane's state when there is no wait. Read by screen readers
/// as one sentence with the numbers spelled out: "San Ysidro, By car, Ready Lane, 25 minutes, 3 lanes
/// open, reported 10:00 AM".
class CbLaneWaitRow extends StatelessWidget {
  /// Creates a row for [lane].
  const CbLaneWaitRow({super.key, required this.lane, this.crossing, this.group});

  /// The lane.
  final CbLaneWait lane;

  /// The crossing name, prefixed to the spoken label so the row makes sense on its own.
  final String? crossing;

  /// The lane group ("By car"), spoken after the crossing: "General" exists both by car and on
  /// foot. [CbBorderWaitCard] passes each group's title.
  final String? group;

  @override
  Widget build(BuildContext context) {
    final c = context.cb;
    final lang = context.cbLang;
    final minutes = lane.state == CbLaneState.open ? lane.minutes : null;
    final details = [
      if (minutes != null && lane.lanesOpen != null) _lanes(lang, lane.lanesOpen!),
      if (minutes != null && lane.reportedAt != null) _reported(lang, lane.reportedAt!),
    ];
    final wait = minutes == null ? null : CbFormat.minutes(lang, Duration(minutes: minutes));
    final spoken = [
      ?crossing,
      ?group,
      lane.name,
      if (minutes != null) CbFormat.minutes(lang, Duration(minutes: minutes), long: true) else _stateText(lang, lane.state),
      if (minutes != null && lane.lanesOpen != null) _lanesSpoken(lang, lane.lanesOpen!),
      if (minutes != null && lane.reportedAt != null) _reported(lang, lane.reportedAt!),
    ].join(', ');

    final Widget value;
    if (wait != null) {
      value = Column(crossAxisAlignment: CrossAxisAlignment.end, mainAxisSize: MainAxisSize.min, children: [
        Text(wait, style: CbType.tabular(CbType.headingSmall).copyWith(color: c.contentPrimary)),
        if (details.isNotEmpty)
          Text(details.join(' · '), textAlign: TextAlign.end, style: CbType.paragraphXsmall.copyWith(color: c.contentSecondary)),
      ]);
    } else if (lane.state == CbLaneState.closed) {
      value = CbBadge.status(_copyClosed.resolve(lang), icon: Icons.block_rounded);
    } else {
      value = Text(_stateText(lang, lane.state), textAlign: TextAlign.end, style: CbType.paragraphSmall.copyWith(color: c.contentSecondary));
    }

    return Semantics(
      container: true,
      label: spoken,
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: _rowMinHeight),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: CbSpace.s200),
          child: Row(children: [
            Expanded(flex: 2, child: Text(lane.name, style: CbType.labelMedium.copyWith(color: c.contentPrimary))),
            const SizedBox(width: CbSpace.s300),
            Expanded(flex: 3, child: Align(alignment: AlignmentDirectional.centerEnd, child: value)),
          ]),
        ),
      ),
    );
  }
}

/// Live wait times at one border crossing: its name and open/closed status, when the times were
/// updated, and every lane grouped by how the guest crosses (by car, on foot). Shows a skeleton
/// while the first answer loads ([loading]) and a note when the times are the last good answer
/// rather than a fresh one ([stale]).
class CbBorderWaitCard extends StatelessWidget {
  /// Creates the card.
  const CbBorderWaitCard({
    super.key,
    required this.crossing,
    this.status = CbCrossingStatus.open,
    this.updatedAt,
    this.updatedLabel,
    this.groups = const [],
    this.loading = false,
    this.stale = false,
  });

  /// Crossing name, a proper noun in both languages: "San Ysidro", "Otay Mesa".
  final String crossing;

  /// Whether the crossing is open.
  final CbCrossingStatus status;

  /// Local time of the latest update; only the time of day is shown: "Updated 10:05 AM".
  final DateTime? updatedAt;

  /// Replaces the built updated line, e.g. to name the time zone ("Updated 4:40 AM Pacific time" /
  /// "Actualizado a las 4:40 a. m., hora del Pacífico") or to say the time was not reported.
  final String? updatedLabel;

  /// Lane groups, usually by car then on foot.
  final List<CbLaneGroup> groups;

  /// Shows the loading skeleton instead of the lanes.
  final bool loading;

  /// The times are the last good answer because the source could not be reached.
  final bool stale;

  @override
  Widget build(BuildContext context) {
    final compact = context.cbWindow == CbWindowClass.compact;
    final padding = EdgeInsets.all(compact ? CbSpace.s400 : CbSpace.s500);
    return CbCard(padding: padding, child: loading ? const _WaitCardSkeleton() : _content(context));
  }

  Widget _content(BuildContext context) {
    final c = context.cb;
    final lang = context.cbLang;
    final warning = cbToneColors(context, CbTone.warning);
    final (statusLabel, statusTone, statusIcon) = switch (status) {
      CbCrossingStatus.open => (const CbCopy('Open', 'Abierto'), CbTone.positive, Icons.check_circle_rounded),
      CbCrossingStatus.closed => (const CbCopy('Closed', 'Cerrado'), CbTone.negative, Icons.block_rounded),
      CbCrossingStatus.unknown => (const CbCopy('Status unknown', 'Estado desconocido'), CbTone.neutral, Icons.help_outline_rounded),
    };
    final updated = updatedAt;
    final updatedText = updatedLabel ??
        (updated == null ? null : CbCopy('Updated ${CbFormat.time(lang, updated)}', 'Actualizado ${CbFormat.time(lang, updated)}').resolve(lang));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      Row(children: [
        Expanded(child: Semantics(header: true, child: Text(crossing, style: CbType.headingMedium.copyWith(color: c.contentPrimary)))),
        const SizedBox(width: CbSpace.s300),
        CbBadge.status(statusLabel.resolve(lang), tone: statusTone, icon: statusIcon),
      ]),
      if (updatedText != null) ...[
        const SizedBox(height: CbSpace.s100),
        Text(updatedText, style: CbType.paragraphSmall.copyWith(color: c.contentSecondary)),
      ],
      if (stale) ...[
        const SizedBox(height: CbSpace.s200),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(Icons.history_rounded, size: CbSize.iconSmall, color: warning.foreground),
          const SizedBox(width: CbSpace.s100),
          Expanded(
            child: Text(
              const CbCopy('Last known times. Live updates are delayed.', 'Últimos tiempos conocidos. Las actualizaciones en vivo van con retraso.').resolve(lang),
              style: CbType.paragraphSmall.copyWith(color: warning.foreground),
            ),
          ),
        ]),
      ],
      for (final group in groups) ...[
        const SizedBox(height: CbSpace.s500),
        _GroupTitle(group: group),
        const SizedBox(height: CbSpace.s100),
        for (var i = 0; i < group.lanes.length; i++) ...[
          if (i > 0) const CbDivider(),
          CbLaneWaitRow(lane: group.lanes[i], crossing: crossing, group: group.title),
        ],
      ],
    ]);
  }
}

class _GroupTitle extends StatelessWidget {
  const _GroupTitle({required this.group});

  final CbLaneGroup group;

  @override
  Widget build(BuildContext context) {
    final icon = group.icon;
    return Semantics(
      header: true,
      child: Row(children: [
        if (icon != null) ...[
          Icon(icon, size: CbSize.iconSmall, color: context.cb.contentSecondary),
          const SizedBox(width: CbSpace.s100),
        ],
        Flexible(child: CbCaption(group.title)),
      ]),
    );
  }
}

// Skeleton bar sizes, echoing a crossing name, the updated line, a group caption, a lane name and
// a wait value.
const double _skeletonTitleWidth = 140;
const double _skeletonTitleHeight = 24;
const double _skeletonLineWidth = 200;
const double _skeletonLineHeight = 12;
const double _skeletonCaptionWidth = 56;
const double _skeletonCaptionHeight = 10;
const double _skeletonNameWidth = 88;
const double _skeletonNameHeight = 14;
const double _skeletonValueWidth = 64;
const double _skeletonValueHeight = 20;

// Lanes per group in the placeholder: cars list three, pedestrians two.
const List<int> _skeletonLanes = [3, 2];

class _WaitCardSkeleton extends StatelessWidget {
  const _WaitCardSkeleton();

  @override
  Widget build(BuildContext context) {
    final lang = context.cbLang;
    Widget row() => const SizedBox(
          height: _rowMinHeight,
          child: Row(children: [
            CbSkeleton(width: _skeletonNameWidth, height: _skeletonNameHeight),
            Spacer(),
            CbSkeleton(width: _skeletonValueWidth, height: _skeletonValueHeight),
          ]),
        );
    return Semantics(
      label: const CbCopy('Loading wait times', 'Cargando tiempos de espera').resolve(lang),
      child: ExcludeSemantics(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          const CbSkeleton(width: _skeletonTitleWidth, height: _skeletonTitleHeight),
          const SizedBox(height: CbSpace.s200),
          const CbSkeleton(width: _skeletonLineWidth, height: _skeletonLineHeight),
          for (final lanes in _skeletonLanes) ...[
            const SizedBox(height: CbSpace.s500),
            const CbSkeleton(width: _skeletonCaptionWidth, height: _skeletonCaptionHeight),
            for (var i = 0; i < lanes; i++) row(),
          ],
        ]),
      ),
    );
  }
}
