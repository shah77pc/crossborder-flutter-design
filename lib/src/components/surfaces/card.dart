import 'package:flutter/widgets.dart';

import '../../foundation/interaction.dart';
import '../../foundation/theme.dart';
import '../../foundation/tokens.dart';

/// How a [CbCard] separates from the ground.
enum CbCardVariant {
  /// No edge, no shadow at rest: grid cards whose photo already defines the shape. Lifts on hover.
  flat,

  /// A hairline `border-subtle` edge on `background-primary`: grouped content, settings, forms.
  outline,

  /// `background-secondary` with `shadow-100`, `shadow-200` on hover: a card floating over a map
  /// or a photo.
  elevated,
}

// A pressed card settles to this scale.
const double _pressedScale = 0.99;

/// A rounded surface (`radius-400`) that groups one subject: a home, a contact card, a crossing,
/// a settings group.
///
/// Without [onPressed] it is a plain surface with no semantics of its own; put links and buttons
/// inside it (a card that holds buttons must not itself be a button). With [onPressed] the whole
/// card is one button or link with one focus ring, a hover lift (one shadow step over
/// `duration-fast`) and a slight settle while pressed. [hovered] lets a plain card lift while one
/// of its inner links is hovered. [clip] lets media run flush to the rounded edge; the edge line
/// is drawn over the media so it never disappears.
class CbCard extends StatelessWidget {
  /// Creates a card.
  const CbCard({
    super.key,
    required this.child,
    this.variant = CbCardVariant.outline,
    this.padding = const EdgeInsets.all(CbSpace.s400),
    this.clip = false,
    this.onPressed,
    this.link = false,
    this.hovered,
    this.selected = false,
    this.semanticLabel,
    this.focusNode,
  });

  /// The content.
  final Widget child;

  /// Edge treatment.
  final CbCardVariant variant;

  /// Space between the edge and [child]; [EdgeInsets.zero] for flush media.
  final EdgeInsetsGeometry padding;

  /// Clips [child] to the rounded shape (photos at the top of a card).
  final bool clip;

  /// Makes the whole card one control. Null keeps it a plain surface.
  final VoidCallback? onPressed;

  /// Announces the card as a link (it opens a page) instead of a button.
  final bool link;

  /// Forces the hover lift on or off; null follows the pointer when [onPressed] is set.
  final bool? hovered;

  /// Marks the card chosen (map preview of the selected pin, picked option): a 2px
  /// `border-selected` edge, announced as selected.
  final bool selected;

  /// Spoken label of a pressable card; defaults to the text inside it.
  final String? semanticLabel;

  /// Focus for a pressable card.
  final FocusNode? focusNode;

  static const BorderRadius _radius = BorderRadius.all(Radius.circular(CbRadius.r400));

  Widget _surface(BuildContext context, {required bool lifted, required bool pressed}) {
    final c = context.cb;
    final shadows = context.cbShadows;
    final fill = variant == CbCardVariant.elevated ? c.backgroundSecondary : c.backgroundPrimary;
    final List<BoxShadow> shadow = switch (variant) {
      CbCardVariant.flat || CbCardVariant.outline => lifted ? shadows.s100 : const [],
      CbCardVariant.elevated => lifted ? shadows.s200 : shadows.s100,
    };
    final Color? edge = selected
        ? c.borderSelected
        : switch (variant) {
            CbCardVariant.outline => lifted ? c.borderOpaque : c.borderSubtle,
            _ => null,
          };
    final duration = context.cbDuration(CbDuration.fast);
    return AnimatedScale(
      scale: pressed ? _pressedScale : 1,
      duration: duration,
      curve: CbEasing.standard,
      child: AnimatedContainer(
        duration: duration,
        curve: CbEasing.standard,
        padding: padding,
        clipBehavior: clip ? Clip.antiAlias : Clip.none,
        decoration: BoxDecoration(color: fill, borderRadius: _radius, boxShadow: shadow),
        foregroundDecoration: edge == null
            ? const BoxDecoration(borderRadius: _radius)
            : BoxDecoration(borderRadius: _radius, border: Border.all(color: edge, width: selected ? CbStroke.thick : CbStroke.hairline)),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final onPressed = this.onPressed;
    if (onPressed == null) {
      final surface = _surface(context, lifted: hovered ?? false, pressed: false);
      return selected ? Semantics(container: true, selected: true, child: surface) : surface;
    }
    final card = CbPressable(
      onPressed: onPressed,
      link: link,
      button: !link,
      selected: selected ? true : null,
      semanticLabel: semanticLabel,
      // A given label replaces the text inside (a pressable card holds no controls of its own).
      excludeSemantics: semanticLabel != null,
      focusNode: focusNode,
      borderRadius: _radius,
      centered: false,
      builder: (context, s) => _surface(context, lifted: hovered ?? s.hovered, pressed: s.pressed),
    );
    // Without a given label the card speaks the text inside it, on its own node.
    return semanticLabel == null ? MergeSemantics(child: card) : card;
  }
}
