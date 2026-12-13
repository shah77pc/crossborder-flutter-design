import 'package:flutter/material.dart';

import '../../foundation/interaction.dart';
import '../../foundation/locale.dart';
import '../../foundation/theme.dart';
import '../../foundation/tokens.dart';
import '../action/link.dart';

const CbCopy _breadcrumbCopy = CbCopy('Breadcrumb', 'Ruta de navegación');
const CbCopy _currentPageCopy = CbCopy('Current page', 'Página actual');

// The brass rule before an eyebrow label.
const double _ruleWidth = CbSpace.s600;

// Below this width a section header puts its action under the title.
const double _stackActionBelow = 480;

/// A short caps label over a heading, led by a brass rule: "Near the border" / "Cerca de la
/// garita", "Contact us" / "Contáctanos". The label is spoken as written, not spelled out.
class CbEyebrow extends StatelessWidget {
  /// Creates an eyebrow; [label] is written in sentence case and upper-cased for display.
  const CbEyebrow({super.key, required this.label, this.rule = true});

  /// One to four words.
  final String label;

  /// Shows the brass rule.
  final bool rule;

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      if (rule) ...[
        ExcludeSemantics(child: SizedBox(width: _ruleWidth, height: CbStroke.thick, child: ColoredBox(color: context.cb.brass))),
        const SizedBox(width: CbSpace.s200),
      ],
      Flexible(child: CbCaption(label)),
    ]);
  }
}

/// The heading that opens a page section: optional [eyebrow], the [title] (a semantic heading
/// at [headingLevel]), an optional [subtitle], and an optional trailing link ("See all 13" /
/// "Ver los 13"). Below 480px the link moves under the text.
class CbSectionHeader extends StatelessWidget {
  /// Creates a section header.
  const CbSectionHeader({super.key, required this.title, this.eyebrow, this.subtitle, this.actionLabel, this.onAction, this.headingLevel = 2});

  /// The section's name: "Homes at a sample building" / "Departamentos en a sample building".
  final String title;

  /// A caps label over the title.
  final String? eyebrow;

  /// One supporting sentence.
  final String? subtitle;

  /// Label of the trailing link.
  final String? actionLabel;

  /// Called by the trailing link.
  final VoidCallback? onAction;

  /// Heading level for assistive tech (1 to 6): 1 for the page title, 2 for sections.
  final int headingLevel;

  @override
  Widget build(BuildContext context) {
    final c = context.cb;
    final text = Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      if (eyebrow != null) ...[CbEyebrow(label: eyebrow!), const SizedBox(height: CbSpace.s200)],
      Semantics(
        header: true,
        headingLevel: headingLevel,
        child: Text(title, style: (headingLevel <= 1 ? CbType.headingXlarge : CbType.headingLarge).copyWith(color: c.contentPrimary)),
      ),
      if (subtitle != null) ...[
        const SizedBox(height: CbSpace.s100),
        Text(subtitle!, style: CbType.paragraphMedium.copyWith(color: c.contentSecondary)),
      ],
    ]);
    if (actionLabel == null) return text;
    final action = CbLink(label: actionLabel!, onPressed: onAction);
    return LayoutBuilder(builder: (context, constraints) {
      if (constraints.maxWidth < _stackActionBelow) {
        return Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [text, const SizedBox(height: CbSpace.s200), action]);
      }
      return Row(crossAxisAlignment: CrossAxisAlignment.end, children: [Expanded(child: text), const SizedBox(width: CbSpace.s400), action]);
    });
  }
}

/// One step of [CbBreadcrumbs].
@immutable
class CbBreadcrumb {
  /// Creates a step; [onPressed] null marks the current page.
  const CbBreadcrumb({required this.label, this.onPressed});

  /// The page's short name: "Apartments" / "Departamentos".
  final String label;

  /// Opens the page; null for the current page (the last step).
  final VoidCallback? onPressed;
}

/// Where the page sits: "a sample building › Apartments › Sample apartment". Ancestors are small
/// links (bloom's `CbLink`) whose brass glyph is a chevron pointing at the next step; the current
/// page is plain text, announced as the current page. Wraps on narrow screens.
class CbBreadcrumbs extends StatelessWidget {
  /// Creates the trail.
  const CbBreadcrumbs({super.key, required this.items});

  /// The steps, root first, current page last.
  final List<CbBreadcrumb> items;

  @override
  Widget build(BuildContext context) {
    final c = context.cb;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: _breadcrumbCopy.of(context),
      child: Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: CbSpace.s200, children: [
        for (var i = 0; i < items.length; i++)
          if (items[i].onPressed != null)
            CbLink(
              label: items[i].label,
              onPressed: items[i].onPressed,
              icon: rtl ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
              style: CbType.labelSmall,
            )
          else
            Semantics(
              // "Current page" is part of the label: hints are often not read.
              label: '${items[i].label}, ${_currentPageCopy.of(context)}',
              excludeSemantics: true,
              child: Text(items[i].label, style: CbType.labelSmall.copyWith(color: c.contentSecondary)),
            ),
      ]),
    );
  }
}

/// One link in [CbFooter].
@immutable
class CbFooterLink {
  /// Creates a footer link.
  const CbFooterLink({required this.label, required this.onPressed, this.external = false});

  /// "Privacy" / "Privacidad", "WhatsApp +1 818 791 8189".
  final String label;

  /// Opens the page or app.
  final VoidCallback onPressed;

  /// Leaves the site (new tab, WhatsApp, the phone app).
  final bool external;
}

/// The page footer: the wordmark with a legal line, the site links and the ways to reach the
/// team, on a `background-secondary` band. Columns wrap on narrow screens.
class CbFooter extends StatelessWidget {
  /// Creates the footer.
  const CbFooter({super.key, required this.brand, this.links = const [], this.contacts = const [], this.legal});

  /// The wordmark.
  final Widget brand;

  /// Site links: The building, Privacy, Terms.
  final List<CbFooterLink> links;

  /// Contact widgets, usually grove's `CbContactActions` or links.
  final List<Widget> contacts;

  /// "© 2026 CrossBorder Living · a sample building, Tijuana".
  final String? legal;

  @override
  Widget build(BuildContext context) {
    final c = context.cb;
    return ColoredBox(
      color: c.backgroundSecondary,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: CbSpace.s600, vertical: CbSpace.s800),
        child: Wrap(spacing: CbSpace.s800, runSpacing: CbSpace.s600, children: [
          Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            brand,
            if (legal != null) ...[
              const SizedBox(height: CbSpace.s300),
              Text(legal!, style: CbType.paragraphXsmall.copyWith(color: c.contentSecondary)),
            ],
          ]),
          if (links.isNotEmpty)
            Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              for (final l in links) CbLink(label: l.label, onPressed: l.onPressed, external: l.external, style: CbType.labelSmall),
            ]),
          if (contacts.isNotEmpty)
            Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              // Each contact is a 44px link, like the links beside them, so the rows line up.
              ...contacts,
            ]),
        ]),
      ),
    );
  }
}

/// The first stop for keyboard users: an invisible link that appears when focused and jumps
/// past the header to the content ("Skip to apartments" / "Saltar a los departamentos"). Put it
/// first in the page, positioned at the top-start corner over the header. Screen readers always
/// reach it.
class CbSkipLink extends StatefulWidget {
  /// Creates the skip link.
  const CbSkipLink({super.key, required this.label, required this.onPressed, this.focusNode, this.autofocus = false});

  /// Where it goes: "Skip to content" / "Saltar al contenido".
  final String label;

  /// Moves focus (and scroll) to the target.
  final VoidCallback onPressed;

  /// Focus for the link, e.g. to return to it after a route change.
  final FocusNode? focusNode;

  /// Takes focus on first build.
  final bool autofocus;

  @override
  State<CbSkipLink> createState() => _CbSkipLinkState();
}

class _CbSkipLinkState extends State<CbSkipLink> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final c = context.cb;
    return IgnorePointer(
      ignoring: !_focused,
      child: CbPressable(
        onPressed: widget.onPressed,
        focusNode: widget.focusNode,
        autofocus: widget.autofocus,
        link: true,
        semanticLabel: widget.label,
        excludeSemantics: true,
        borderRadius: BorderRadius.circular(CbRadius.pill),
        onFocusChanged: (f) => setState(() => _focused = f),
        builder: (context, s) => Opacity(
          opacity: _focused ? 1 : 0,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: CbSpace.s400, vertical: CbSpace.s300),
            decoration: BoxDecoration(color: c.accent, borderRadius: BorderRadius.circular(CbRadius.pill), boxShadow: context.cbShadows.s200),
            child: Text(widget.label, style: CbType.labelMedium.copyWith(color: c.contentOnAccent)),
          ),
        ),
      ),
    );
  }
}
