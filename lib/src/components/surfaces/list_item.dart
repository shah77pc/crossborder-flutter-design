import 'package:flutter/material.dart';

import '../../foundation/interaction.dart';
import '../../foundation/theme.dart';
import '../../foundation/tokens.dart';

// Row heights: dense rows (settings, menus) and default rows (conversations, payments).
const double _denseHeight = 56;
const double _defaultHeight = 72;

// Width of the brass rail on a selected row.
const double _rail = 3;

/// A row of one item: a conversation in the inbox, a payment, a nearby place, a setting.
///
/// Anatomy: optional [leading] (avatar, icon, thumbnail), [title] with an optional two-line
/// [subtitle], optional [meta] (a time or a short value) and [trailing] widget, and a chevron
/// when the row opens a page. Rows are at least 56 ([dense]) or 72 pixels high and grow with
/// their text. With [onPressed] the row is one control with a hover fill (`background-tertiary`)
/// and one focus ring; [selected] adds the fill and a brass rail at the start edge. A [trailing]
/// control (a switch, a menu button) sits beside the row's control, never inside it, so each is
/// its own focus stop and node.
class CbListItem extends StatefulWidget {
  /// Creates a row.
  const CbListItem({
    super.key,
    required this.title,
    this.subtitle,
    this.meta,
    this.leading,
    this.trailing,
    this.chevron = false,
    this.onPressed,
    this.link = false,
    this.selected = false,
    this.dense = false,
    this.semanticLabel,
  });

  /// The item's name, one line: "Sample apartment · a sample building".
  final String title;

  /// Up to two lines of detail: "Thanks! See you Friday." / "¡Gracias! Nos vemos el viernes.".
  final String? subtitle;

  /// A short trailing value in `paragraph-xsmall`: "2:14 PM", "$2,450 MXN".
  final String? meta;

  /// A 40px avatar, a 24px icon or a thumbnail.
  final Widget? leading;

  /// Any trailing widget: a badge, a switch, a small button.
  final Widget? trailing;

  /// Shows a chevron: the row opens another page.
  final bool chevron;

  /// Makes the row one control; null keeps it static.
  final VoidCallback? onPressed;

  /// Announces the row as a link (it navigates).
  final bool link;

  /// Marks the current row (the open conversation).
  final bool selected;

  /// 56px rows for menus and settings instead of 72px.
  final bool dense;

  /// Spoken label; defaults to title, subtitle and meta joined.
  final String? semanticLabel;

  @override
  State<CbListItem> createState() => _CbListItemState();
}

class _CbListItemState extends State<CbListItem> {
  bool _hovered = false;

  // Title, subtitle, meta and chevron: the part of the row the control covers.
  Widget _content(BuildContext context) {
    final c = context.cb;
    final w = widget;
    // A pressable row speaks its joined label once; its text must not repeat it.
    final quiet = w.onPressed != null;
    return Row(children: [
      if (w.leading != null) ...[w.leading!, const SizedBox(width: CbSpace.s300)],
      Expanded(
        child: ExcludeSemantics(
          excluding: quiet,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text(w.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: CbType.labelLarge.copyWith(color: c.contentPrimary)),
            if (w.subtitle != null) ...[
              const SizedBox(height: CbSpace.s0),
              Text(w.subtitle!, maxLines: 2, overflow: TextOverflow.ellipsis, style: CbType.paragraphSmall.copyWith(color: c.contentSecondary)),
            ],
          ]),
        ),
      ),
      if (w.meta != null) ...[
        const SizedBox(width: CbSpace.s300),
        ExcludeSemantics(
          excluding: quiet,
          child: Text(w.meta!, maxLines: 1, style: CbType.tabular(CbType.paragraphXsmall).copyWith(color: c.contentSecondary)),
        ),
      ],
      if (w.chevron) ...[
        const SizedBox(width: CbSpace.s200),
        Icon(Directionality.of(context) == TextDirection.rtl ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
            size: CbSize.iconMedium, color: c.contentTertiary),
      ],
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.cb;
    final w = widget;
    final onPressed = w.onPressed;
    final minHeight = w.dense ? _denseHeight : _defaultHeight;
    final active = w.selected || _hovered;
    // The control covers the full row height, padding included, so the row stays 56 or 72.
    final content = ConstrainedBox(
      constraints: BoxConstraints(minHeight: minHeight),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: CbSpace.s300),
        child: Align(alignment: AlignmentDirectional.centerStart, widthFactor: 1, heightFactor: 1, child: _content(context)),
      ),
    );
    final Widget main;
    if (onPressed != null) {
      main = CbPressable(
        onPressed: onPressed,
        link: w.link,
        button: !w.link,
        selected: w.selected ? true : null,
        semanticLabel: w.semanticLabel ?? [w.title, ?w.subtitle, ?w.meta].join(', '),
        excludeSemantics: true,
        borderRadius: BorderRadius.circular(CbRadius.r100),
        centered: false,
        onHoverChanged: (h) => setState(() => _hovered = h),
        builder: (context, s) => content,
      );
    } else {
      main = Semantics(container: true, selected: w.selected ? true : null, label: w.semanticLabel, child: content);
    }
    return AnimatedContainer(
      duration: context.cbDuration(CbDuration.fast),
      curve: CbEasing.standard,
      constraints: BoxConstraints(minHeight: minHeight),
      decoration: BoxDecoration(
        color: active ? c.backgroundTertiary : c.backgroundTertiary.withValues(alpha: 0),
        border: BorderDirectional(start: BorderSide(color: w.selected ? c.brass : c.brass.withValues(alpha: 0), width: _rail)),
      ),
      padding: const EdgeInsetsDirectional.only(start: CbSpace.s400 - _rail, end: CbSpace.s400),
      child: Row(children: [
        Expanded(child: main),
        if (w.trailing != null) ...[const SizedBox(width: CbSpace.s300), w.trailing!],
      ]),
    );
  }
}
