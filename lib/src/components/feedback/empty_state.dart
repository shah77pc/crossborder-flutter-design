import 'package:flutter/material.dart';

import '../../foundation/theme.dart';
import '../../foundation/tokens.dart';
import '../action/action.dart';

// Diameter of the icon disc; compact empty states use the smaller one.
const double _disc = CbSpace.s1600;
const double _discCompact = CbSpace.s1200;

// Text measure of an empty state, so lines stay readable in a wide column.
const double _maxWidth = 400;

// The large icon inside the disc; past the largest icon token, half the disc.
const double _iconLarge = _disc / 2;

/// What a region shows when it has nothing to show yet: no homes match the filters, nothing saved,
/// no messages, the border data could not load, the connection dropped.
///
/// Anatomy: an [icon] in a quiet disc, a [title] that names the situation, an optional [message]
/// that says what to do, and up to two actions (bloom's buttons): the primary fixes it ("Show all
/// homes" / "Ver todos"), the secondary offers a way out ("Message us" / "Escríbenos"). [compact]
/// fits inside cards and sheets.
class CbEmptyState extends StatelessWidget {
  /// Creates an empty state.
  const CbEmptyState({
    super.key,
    this.icon,
    required this.title,
    this.message,
    this.primaryLabel,
    this.onPrimary,
    this.secondaryLabel,
    this.onSecondary,
    this.compact = false,
  });

  /// A rounded icon for the situation: `search_off_rounded`, `favorite_border_rounded`,
  /// `cloud_off_rounded`.
  final IconData? icon;

  /// Names the situation: "No homes match these filters" / "Ningún departamento coincide".
  final String title;

  /// One sentence on what to do next.
  final String? message;

  /// Label of the primary action.
  final String? primaryLabel;

  /// Called by the primary action.
  final VoidCallback? onPrimary;

  /// Label of the secondary action.
  final String? secondaryLabel;

  /// Called by the secondary action.
  final VoidCallback? onSecondary;

  /// Smaller icon and type, for cards and sheets.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final c = context.cb;
    final disc = compact ? _discCompact : _disc;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _maxWidth),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: CbSpace.s400, vertical: compact ? CbSpace.s400 : CbSpace.s800),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            if (icon != null) ...[
              ExcludeSemantics(
                child: Container(
                  width: disc,
                  height: disc,
                  decoration: BoxDecoration(color: c.backgroundSecondary, shape: BoxShape.circle),
                  child: Icon(icon, size: compact ? CbSize.iconLarge : _iconLarge, color: c.contentSecondary),
                ),
              ),
              SizedBox(height: compact ? CbSpace.s300 : CbSpace.s400),
            ],
            Semantics(
              header: true,
              child: Text(title, textAlign: TextAlign.center, style: (compact ? CbType.labelLarge : CbType.headingSmall).copyWith(color: c.contentPrimary)),
            ),
            if (message != null) ...[
              const SizedBox(height: CbSpace.s200),
              Text(message!, textAlign: TextAlign.center, style: CbType.paragraphSmall.copyWith(color: c.contentSecondary)),
            ],
            if (primaryLabel != null || secondaryLabel != null) ...[
              SizedBox(height: compact ? CbSpace.s400 : CbSpace.s600),
              Wrap(alignment: WrapAlignment.center, spacing: CbSpace.s200, runSpacing: CbSpace.s200, children: [
                if (secondaryLabel != null)
                  CbButton(label: secondaryLabel!, kind: CbButtonKind.secondary, size: compact ? CbButtonSize.small : CbButtonSize.medium, onPressed: onSecondary),
                if (primaryLabel != null)
                  CbButton(label: primaryLabel!, size: compact ? CbButtonSize.small : CbButtonSize.medium, onPressed: onPrimary),
              ]),
            ],
          ]),
        ),
      ),
    );
  }
}
