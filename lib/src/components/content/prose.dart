import 'package:flutter/material.dart';

import '../../foundation/theme.dart';
import '../../foundation/tokens.dart';

enum _ProseKind { heading, paragraph, bullets, callout }

/// One block of a [CbProse] page: a section heading, a paragraph, a bulleted list or a callout box.
@immutable
class CbProseBlock {
  /// A section heading, optionally numbered: `CbProseBlock.heading('Who we are', number: '1')`.
  const CbProseBlock.heading(String this.text, {this.number})
      : _kind = _ProseKind.heading,
        items = const [],
        title = null,
        selectable = false;

  /// A paragraph of running text.
  const CbProseBlock.paragraph(String this.text)
      : _kind = _ProseKind.paragraph,
        items = const [],
        number = null,
        title = null,
        selectable = false;

  /// A bulleted list, one string per item.
  const CbProseBlock.bullets(this.items)
      : _kind = _ProseKind.bullets,
        text = null,
        number = null,
        title = null,
        selectable = false;

  /// A boxed aside with an optional [title]: the operator's address, a note about payments.
  /// [selectable] lets readers copy the body (addresses, phone numbers).
  const CbProseBlock.callout(String body, {this.title, this.selectable = true})
      : _kind = _ProseKind.callout,
        text = body,
        items = const [],
        number = null;

  final _ProseKind _kind;

  /// The heading, paragraph or callout text.
  final String? text;

  /// The heading number, shown before it: "1".
  final String? number;

  /// The list items.
  final List<String> items;

  /// The callout title.
  final String? title;

  /// Whether the callout body can be selected and copied.
  final bool selectable;
}

// Line height for running text: looser than UI text so long passages stay easy to follow.
const double _proseLineHeight = 1.6;

// Diameter of a bullet mark.
const double _bulletSize = 6;

// A readable measure: about 70 characters of paragraph text per line.
const double _defaultMeasure = 720;

/// Long-form text set for reading: the privacy policy and terms, house rules, the guest guide.
///
/// A page title with an "updated" line, then [blocks] in order: numbered section headings (real
/// headings for screen-reader navigation), paragraphs at a relaxed line height, bulleted lists with
/// small brass marks, and callout boxes whose text can be selected and copied. The column keeps a
/// readable measure ([maxWidth]) and starts at the reading edge. It does not scroll; put it in the
/// page's scroll view.
class CbProse extends StatelessWidget {
  /// Creates the text.
  const CbProse({super.key, this.title, this.updated, required this.blocks, this.maxWidth = _defaultMeasure});

  /// Page title: "Privacy policy and terms" / "Aviso de privacidad y términos".
  final String? title;

  /// The line under the title: "Last updated Nov 15, 2026" / "Última actualización: 15 nov 2026".
  final String? updated;

  /// The content, in reading order.
  final List<CbProseBlock> blocks;

  /// Widest the column grows.
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final c = context.cb;
    final title = this.title;
    final updated = this.updated;
    final body = CbType.paragraphMedium.copyWith(color: c.contentPrimary, height: _proseLineHeight);
    final children = <Widget>[
      if (title != null) Semantics(header: true, child: Text(title, style: CbType.headingXlarge.copyWith(color: c.contentPrimary))),
      if (updated != null) ...[
        const SizedBox(height: CbSpace.s200),
        Text(updated, style: CbType.paragraphSmall.copyWith(color: c.contentSecondary)),
      ],
    ];
    for (var i = 0; i < blocks.length; i++) {
      final b = blocks[i];
      final first = i == 0 && children.isEmpty;
      switch (b._kind) {
        case _ProseKind.heading:
          final number = b.number;
          children.add(Padding(
            padding: EdgeInsets.only(top: first ? 0 : CbSpace.s800, bottom: CbSpace.s300),
            child: Semantics(
              header: true,
              child: Text.rich(
                TextSpan(children: [
                  if (number != null) TextSpan(text: '$number. ', style: TextStyle(color: c.contentSecondary)),
                  TextSpan(text: b.text),
                ]),
                style: CbType.headingMedium.copyWith(color: c.contentPrimary),
              ),
            ),
          ));
        case _ProseKind.paragraph:
          children.add(Padding(padding: const EdgeInsets.only(bottom: CbSpace.s300), child: Text(b.text!, style: body)));
        case _ProseKind.bullets:
          for (final item in b.items) {
            children.add(Padding(
              padding: const EdgeInsets.only(bottom: CbSpace.s200),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                // The mark sits on the first line's x-height.
                Padding(
                  padding: EdgeInsets.only(top: ((body.fontSize ?? 16) * _proseLineHeight - _bulletSize) / 2),
                  child: ExcludeSemantics(
                    child: Container(width: _bulletSize, height: _bulletSize, decoration: BoxDecoration(color: c.brass, shape: BoxShape.circle)),
                  ),
                ),
                const SizedBox(width: CbSpace.s300),
                Expanded(child: Text(item, style: body)),
              ]),
            ));
          }
        case _ProseKind.callout:
          final calloutTitle = b.title;
          final secondary = CbType.paragraphMedium.copyWith(color: c.contentSecondary, height: _proseLineHeight);
          children.add(Container(
            margin: const EdgeInsets.only(top: CbSpace.s100, bottom: CbSpace.s300),
            padding: const EdgeInsets.all(CbSpace.s400),
            decoration: BoxDecoration(
              color: c.backgroundSecondary,
              borderRadius: BorderRadius.circular(CbRadius.r300),
              border: Border.all(color: c.borderSubtle, width: CbStroke.hairline),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
              if (calloutTitle != null) ...[
                Text(calloutTitle, style: CbType.labelLarge.copyWith(color: c.contentPrimary)),
                const SizedBox(height: CbSpace.s100),
              ],
              if (b.selectable) SelectableText(b.text!, style: secondary) else Text(b.text!, style: secondary),
            ]),
          ));
      }
    }
    return Align(
      alignment: AlignmentDirectional.topStart,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: children),
      ),
    );
  }
}
