import 'package:flutter/material.dart';

import '../../foundation/interaction.dart';
import '../../foundation/theme.dart';
import '../../foundation/tokens.dart';

// Smallest status pill height and count disc size; no token covers badge geometry. Both grow
// with the text (200% text resize).
const double _pillHeight = 24;
const double _countSize = 20;
const double _dotSize = 8;

// How far an anchored badge (ring included) reaches back over its glyph: a third of a 24px icon.
const double _anchorOverlap = CbSpace.s200;

enum _CbBadgeKind { status, count, dot }

/// A small label that marks status or quantity: a status pill ("Verified" / "Verificado",
/// "Paid" / "Pagado"), an unread or saved count on an icon, or a dot that says "something new".
///
/// Status pills take a [CbTone] (atlas's foundation tones) and an optional 16px icon so meaning
/// never rests on color alone. Counts cap at [max] ("99+"). Badges never take focus: they
/// describe the thing they sit on. Anchor counts and dots to an icon with [CbBadgeAnchor].
class CbBadge extends StatelessWidget {
  /// A status pill: [label] on the tone's subtle fill, or on its solid fill when [strong].
  const CbBadge.status(String this.label, {super.key, this.tone = CbTone.neutral, this.icon, this.strong = false, this.live = false})
      : _kind = _CbBadgeKind.status,
        count = 0,
        max = 99,
        semanticLabel = null;

  /// A count disc for unread messages, saved homes or open requests. Nothing renders when
  /// [count] is zero or less.
  const CbBadge.count(this.count, {super.key, this.max = 99, this.tone = CbTone.negative, this.semanticLabel, this.live = false})
      : _kind = _CbBadgeKind.count,
        label = null,
        icon = null,
        strong = true;

  /// A dot: something new, without a number. Silent unless [semanticLabel] is set.
  const CbBadge.dot({super.key, this.tone = CbTone.negative, this.semanticLabel})
      : _kind = _CbBadgeKind.dot,
        label = null,
        icon = null,
        count = 0,
        max = 99,
        strong = true,
        live = false;

  final _CbBadgeKind _kind;

  /// The pill text, a word or two in sentence case: "Available" / "Disponible".
  final String? label;

  /// The count shown by [CbBadge.count].
  final int count;

  /// Counts above this read "[max]+".
  final int max;

  /// Color family from atlas's tones; neutral for plain facts, positive/warning/negative/info for
  /// states, brand or signature for product marks.
  final CbTone tone;

  /// Optional 16px leading icon on a status pill.
  final IconData? icon;

  /// Solid fill instead of the subtle one: reserve for the one status that must stand out.
  final bool strong;

  /// Announces changes politely (payment status, live connection state).
  final bool live;

  /// Spoken text for counts and dots: "3 unread messages" / "3 mensajes sin leer". Counts read
  /// their number when it is null; dots stay silent.
  final String? semanticLabel;

  /// The text a count disc shows: "7", "99+".
  @visibleForTesting
  String get countText => count > max ? '$max+' : '$count';

  @override
  Widget build(BuildContext context) {
    final t = cbToneColors(context, tone);
    switch (_kind) {
      case _CbBadgeKind.status:
        final fg = strong ? t.onSolid : t.foreground;
        return Semantics(
          container: true,
          liveRegion: live,
          child: Container(
            constraints: const BoxConstraints(minHeight: _pillHeight),
            padding: EdgeInsetsDirectional.fromSTEB(icon == null ? CbSpace.s200 : CbSpace.s100, CbSpace.s0, CbSpace.s200, CbSpace.s0),
            decoration: BoxDecoration(color: strong ? t.solid : t.background, borderRadius: BorderRadius.circular(CbRadius.pill)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (icon != null) ...[Icon(icon, size: CbSize.iconSmall, color: fg), const SizedBox(width: CbSpace.s100)],
              Flexible(child: Text(label!, maxLines: 1, overflow: TextOverflow.ellipsis, style: CbType.labelSmall.copyWith(color: fg))),
            ]),
          ),
        );
      case _CbBadgeKind.count:
        if (count <= 0) return const SizedBox.shrink();
        return Semantics(
          container: true,
          liveRegion: live,
          label: semanticLabel ?? countText,
          excludeSemantics: true,
          child: Container(
            constraints: const BoxConstraints(minWidth: _countSize, minHeight: _countSize),
            padding: const EdgeInsets.symmetric(horizontal: CbSpace.s100),
            decoration: BoxDecoration(color: t.solid, borderRadius: BorderRadius.circular(CbRadius.pill)),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Text(countText, maxLines: 1, style: CbType.tabular(CbType.labelSmall).copyWith(color: t.onSolid, height: 1)),
            ),
          ),
        );
      case _CbBadgeKind.dot:
        final dot = Container(width: _dotSize, height: _dotSize, decoration: BoxDecoration(color: t.solid, shape: BoxShape.circle));
        if (semanticLabel == null) return ExcludeSemantics(child: dot);
        return Semantics(container: true, label: semanticLabel, child: dot);
    }
  }
}

/// Pins a [CbBadge.count] or [CbBadge.dot] to the top-end corner of an icon, reaching back over
/// the glyph by 8px (a third of a 24px icon) whatever the badge's width, with a ring in the ground
/// color so the badge stays legible where it overlaps. A null [badge] shows [child] alone.
class CbBadgeAnchor extends StatelessWidget {
  /// Anchors [badge] to [child].
  const CbBadgeAnchor({super.key, required this.child, required this.badge, this.ringColor});

  /// Usually a 24px icon.
  final Widget child;

  /// The count or dot; null hides it.
  final Widget? badge;

  /// The ring around the badge; defaults to `background-primary`. Pass the surface color when
  /// the icon sits on another ground.
  final Color? ringColor;

  @override
  Widget build(BuildContext context) {
    final badge = this.badge;
    if (badge == null) return child;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Stack(clipBehavior: Clip.none, children: [
      child,
      PositionedDirectional(
        top: 0,
        end: 0,
        // The badge starts just past the glyph's top-end corner and steps back over it by
        // [_anchorOverlap], so a wide "9+" covers no more of the glyph than a dot.
        child: FractionalTranslation(
          translation: Offset(rtl ? -1 : 1, -0.5),
          child: Transform.translate(
            offset: Offset(rtl ? _anchorOverlap : -_anchorOverlap, 0),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: ringColor ?? context.cb.backgroundPrimary,
                borderRadius: BorderRadius.circular(CbRadius.pill),
              ),
              child: Padding(padding: const EdgeInsets.all(CbStroke.thick), child: badge),
            ),
          ),
        ),
      ),
    ]);
  }
}
