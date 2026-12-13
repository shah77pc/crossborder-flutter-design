import 'package:flutter/material.dart';

import '../../foundation/interaction.dart';
import '../../foundation/selection.dart';
import '../../foundation/theme.dart';
import '../../foundation/tokens.dart';
import 'field.dart';

/// A box the user ticks to opt in or pick any number of items: "I agree to the house rules",
/// amenity filters, admin bulk selection.
///
/// The whole row (box, label and description) is one 44px-tall control: tap, Enter or Space
/// toggles it. A null [value] shows the mixed state of a "select all" parent; pressing it turns
/// everything on. Spoken as a checkbox with its label, description and checked, unchecked or mixed
/// state; an [error] is part of the spoken hint and is announced when it appears.
class CbCheckbox extends StatefulWidget {
  /// Creates a checkbox. [onChanged] null shows the disabled state.
  const CbCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
    this.label,
    this.description,
    this.error,
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
  });

  /// True checked, false unchecked, null mixed.
  final bool? value;

  /// Called with the new value: true from unchecked or mixed, false from checked. Null shows the
  /// disabled state.
  final ValueChanged<bool>? onChanged;

  /// Text after the box: "Free parking" / "Estacionamiento gratis".
  final String? label;

  /// Second line under the label, for consequences or detail.
  final String? description;

  /// Error under the row, e.g. "Accept the house rules to continue" /
  /// "Acepta las reglas de la casa para continuar". Draws the box in `negative`.
  final String? error;

  /// Spoken name when there is no visible [label] (a table row's selection box).
  final String? semanticLabel;

  /// Focus node; one is created when omitted.
  final FocusNode? focusNode;

  /// Focuses the checkbox when it is first built.
  final bool autofocus;

  @override
  State<CbCheckbox> createState() => _CbCheckboxState();
}

class _CbCheckboxState extends State<CbCheckbox> {
  @override
  void didUpdateWidget(CbCheckbox old) {
    super.didUpdateWidget(old);
    CbFieldMessage.announceChange(context, old.error, widget.error);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onChanged != null;
    final row = CbChoiceRow(
      onPressed: enabled ? () => widget.onChanged!(widget.value != true) : null,
      label: widget.label,
      description: widget.description,
      semanticLabel: widget.semanticLabel,
      hint: widget.error,
      checked: widget.value ?? false,
      mixed: widget.value == null,
      focusNode: widget.focusNode,
      autofocus: widget.autofocus,
      glyph: (s) => CbCheckGlyph(value: widget.value, error: widget.error != null, hovered: s.hovered, enabled: s.enabled),
    );
    if (widget.error == null) return row;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      row,
      CbFieldMessage(status: CbFieldStatus.error, message: widget.error),
    ]);
  }
}

/// A labeled group of checkboxes: "Amenities" / "Comodidades". The group label is spoken before
/// the first box; an [error] for the whole group sits under it.
class CbCheckboxGroup extends StatelessWidget {
  /// Creates a group of [children], usually [CbCheckbox]es.
  const CbCheckboxGroup({super.key, this.label, required this.children, this.helper, this.error, this.optional = false});

  /// Group label above the boxes.
  final String? label;

  /// The checkboxes, stacked with no extra gap (each row is already 44px tall).
  final List<Widget> children;

  /// Helper line under the label: "Choose all that apply" / "Elige todas las que apliquen".
  final String? helper;

  /// Error for the group: "Choose at least one" / "Elige al menos una".
  final String? error;

  /// Appends the optional marker to [label].
  final bool optional;

  @override
  Widget build(BuildContext context) {
    final c = context.cb;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: [?label, if (optional) CbFieldLabel.optionalMarker(context), ?error ?? helper].join(', '),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        if (label != null) CbFieldLabel(label!, optional: optional),
        if (helper != null)
          ExcludeSemantics(
            child: Padding(
              padding: const EdgeInsets.only(bottom: CbSpace.s100),
              child: Text(helper!, style: CbType.paragraphSmall.copyWith(color: c.contentSecondary)),
            ),
          ),
        ...children,
        if (error != null) CbFieldMessage(status: CbFieldStatus.error, message: error),
      ]),
    );
  }
}

/// The row shared by [CbCheckbox], `CbRadio` and other selectable rows: a 20px glyph in a 44px
/// target, then the label and an optional description. The whole row is one pressable control
/// with one semantics node and one focus ring.
class CbChoiceRow extends StatelessWidget {
  /// Creates a choice row; [glyph] draws the mark for the current interaction state.
  const CbChoiceRow({
    super.key,
    required this.onPressed,
    required this.glyph,
    this.label,
    this.description,
    this.semanticLabel,
    this.hint,
    this.checked,
    this.mixed,
    this.selected,
    this.inMutuallyExclusiveGroup = false,
    this.focusNode,
    this.autofocus = false,
  });

  /// Called on tap, Enter or Space. Null disables the row.
  final VoidCallback? onPressed;

  /// Draws the 20px mark.
  final Widget Function(CbInteraction state) glyph;

  /// Visible label.
  final String? label;

  /// Second line under the label.
  final String? description;

  /// Spoken name when there is no visible [label].
  final String? semanticLabel;

  /// Extra spoken hint, e.g. an error.
  final String? hint;

  /// Checkbox checked state, spoken.
  final bool? checked;

  /// Checkbox mixed state, spoken.
  final bool? mixed;

  /// Radio selected state, spoken.
  final bool? selected;

  /// True for radios: announces the row as one of a set.
  final bool inMutuallyExclusiveGroup;

  /// Focus node; one is created when omitted.
  final FocusNode? focusNode;

  /// Focuses the row when it is first built.
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return CbPressable(
      onPressed: onPressed,
      semanticLabel: [?(semanticLabel ?? label), ?description].join(', '),
      hint: hint,
      button: false,
      checked: checked,
      mixed: mixed,
      selected: selected,
      inMutuallyExclusiveGroup: inMutuallyExclusiveGroup,
      excludeSemantics: true,
      focusNode: focusNode,
      autofocus: autofocus,
      borderRadius: BorderRadius.circular(CbRadius.r200),
      centered: label == null,
      builder: (context, s) {
        final c = context.cb;
        final mark = SizedBox.square(dimension: CbSize.touchTarget, child: Center(child: glyph(s)));
        if (label == null) return mark;
        return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          mark,
          Expanded(
            child: Padding(
              // Centers the first line of the label on the 44px mark.
              padding: const EdgeInsetsDirectional.only(top: CbSpace.s300, bottom: CbSpace.s300, end: CbSpace.s200),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text(label!, style: CbType.paragraphMedium.copyWith(color: enabled ? c.contentPrimary : c.contentDisabled)),
                if (description != null)
                  Padding(
                    padding: const EdgeInsets.only(top: CbSpace.s0),
                    child: Text(description!, style: CbType.paragraphSmall.copyWith(color: enabled ? c.contentSecondary : c.contentDisabled)),
                  ),
              ]),
            ),
          ),
        ]);
      },
    );
  }
}
