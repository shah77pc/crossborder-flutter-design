import 'package:flutter/widgets.dart';

import '../../foundation/theme.dart';
import '../../foundation/tokens.dart';

/// How heavy a [CbDivider] is.
enum CbDividerWeight {
  /// A 1px `border-subtle` line between rows and inside cards.
  hairline,

  /// An 8px `background-secondary` band between page sections on phones.
  section,
}

// Height of the section band; no space token is a divider thickness.
const double _sectionBand = CbSpace.s200;

/// A line that separates content: rows in a list, groups in a card, sections of a home's page.
///
/// Prefer space over lines; use a divider when items would otherwise run together. A [label]
/// centers a word on the line ("or" / "o", "Today" / "Hoy"); the label is read, the line is not.
class CbDivider extends StatelessWidget {
  /// Creates a divider.
  const CbDivider({super.key, this.axis = Axis.horizontal, this.indent = 0, this.endIndent = 0, this.weight = CbDividerWeight.hairline, this.label});

  /// Horizontal (between stacked items, needs a bounded width) or vertical (between items in a
  /// row, needs a bounded height: a row of fixed height or one inside an `IntrinsicHeight`).
  final Axis axis;

  /// Empty space before the line, e.g. to start under a row's text past its avatar.
  final double indent;

  /// Empty space after the line.
  final double endIndent;

  /// Hairline or section band.
  final CbDividerWeight weight;

  /// A short centered word on a horizontal hairline.
  final String? label;

  @override
  Widget build(BuildContext context) {
    final c = context.cb;
    final section = weight == CbDividerWeight.section;
    final thickness = section ? _sectionBand : CbStroke.hairline;
    final color = section ? c.backgroundSecondary : c.borderSubtle;
    if (axis == Axis.vertical) {
      return ExcludeSemantics(
        child: Padding(
          padding: EdgeInsets.only(top: indent, bottom: endIndent),
          child: SizedBox(width: thickness, height: double.infinity, child: ColoredBox(color: color)),
        ),
      );
    }
    // Spans the width it is given; a horizontal divider needs a bounded width.
    final line = SizedBox(width: double.infinity, height: thickness, child: ColoredBox(color: color));
    final label = this.label;
    if (label == null || section) {
      return ExcludeSemantics(child: Padding(padding: EdgeInsetsDirectional.only(start: indent, end: endIndent), child: line));
    }
    return Padding(
      padding: EdgeInsetsDirectional.only(start: indent, end: endIndent),
      child: Row(children: [
        Expanded(child: ExcludeSemantics(child: line)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: CbSpace.s300),
          child: Text(label, style: CbType.labelSmall.copyWith(color: c.contentSecondary)),
        ),
        Expanded(child: ExcludeSemantics(child: line)),
      ]),
    );
  }
}
