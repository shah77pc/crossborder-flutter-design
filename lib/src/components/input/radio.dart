import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/selection.dart';
import '../../foundation/interaction.dart';
import '../../foundation/theme.dart';
import '../../foundation/tokens.dart';
import 'checkbox.dart';
import 'field.dart';

/// One choice of a single-choice set, for custom layouts. Prefer [CbRadioGroup], which adds the
/// group label, roving focus and arrow keys.
///
/// The whole row is the control: tap, Enter or Space selects it. Spoken as a radio button, one of
/// a set, with its label and checked state.
class CbRadio<T> extends StatelessWidget {
  /// Creates a radio. [onChanged] null shows the disabled state.
  const CbRadio({
    super.key,
    required this.value,
    required this.groupValue,
    required this.onChanged,
    this.label,
    this.description,
    this.error = false,
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
  });

  /// The value this radio stands for.
  final T value;

  /// The selected value of the set; this radio is on when it equals [value].
  final T? groupValue;

  /// Called with [value] when selected. Null shows the disabled state.
  final ValueChanged<T>? onChanged;

  /// Text after the mark: "Pay with Bitcoin" / "Pagar con Bitcoin".
  final String? label;

  /// Second line under the label: fees, timing.
  final String? description;

  /// Draws the mark in `negative`; the group shows the message.
  final bool error;

  /// Spoken name when there is no visible [label].
  final String? semanticLabel;

  /// Focus node; one is created when omitted.
  final FocusNode? focusNode;

  /// Focuses the radio when it is first built.
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final selected = value == groupValue;
    return CbChoiceRow(
      onPressed: onChanged == null ? null : () => onChanged!(value),
      label: label,
      description: description,
      semanticLabel: semanticLabel,
      checked: selected,
      inMutuallyExclusiveGroup: true,
      focusNode: focusNode,
      autofocus: autofocus,
      glyph: (s) => CbRadioGlyph(selected: selected, error: error, hovered: s.hovered, enabled: s.enabled),
    );
  }
}

/// One option of a [CbRadioGroup].
@immutable
class CbRadioOption<T> {
  /// Creates an option.
  const CbRadioOption(this.value, this.label, {this.description, this.enabled = true});

  /// The value reported when chosen.
  final T value;

  /// Visible label.
  final String label;

  /// Second line under the label.
  final String? description;

  /// False disables this option only.
  final bool enabled;
}

/// A labeled set of mutually exclusive options: payment method, crossing lane, cancellation
/// policy. Use it for two to six visible choices; use a select for longer lists.
///
/// One Tab stop (the selected option, else the first enabled one); the arrow keys move to the
/// next or previous enabled option and select it, wrapping at the ends, as radio groups do on
/// the web. The group label and its helper or error are spoken when focus enters.
class CbRadioGroup<T> extends StatefulWidget {
  /// Creates a radio group. [onChanged] null disables every option.
  const CbRadioGroup({
    super.key,
    this.label,
    required this.options,
    required this.value,
    required this.onChanged,
    this.axis = Axis.vertical,
    this.helper,
    this.error,
    this.optional = false,
  });

  /// Group label above the options: "Payment method" / "Forma de pago".
  final String? label;

  /// The options, in display order.
  final List<CbRadioOption<T>> options;

  /// The selected value, or null for none yet.
  final T? value;

  /// Called with the chosen value. Null disables the group.
  final ValueChanged<T>? onChanged;

  /// Vertical stacks the options; horizontal lays them in a wrapping row (two or three short
  /// options only; Spanish labels run about 30% longer).
  final Axis axis;

  /// Helper line under the label.
  final String? helper;

  /// Error for the group: "Choose a payment method" / "Elige una forma de pago".
  final String? error;

  /// Appends the optional marker to [label].
  final bool optional;

  @override
  State<CbRadioGroup<T>> createState() => _CbRadioGroupState<T>();
}

class _CbRadioGroupState<T> extends State<CbRadioGroup<T>> with CbRovingFocus {
  bool _enabledAt(int i) => widget.onChanged != null && widget.options[i].enabled;

  int get _selectedIndex => widget.options.indexWhere((o) => o.value == widget.value);

  int get _tabStop {
    final selected = _selectedIndex;
    if (selected >= 0 && _enabledAt(selected)) return selected;
    for (var i = 0; i < widget.options.length; i++) {
      if (_enabledAt(i)) return i;
    }
    return -1;
  }

  @override
  void didUpdateWidget(CbRadioGroup<T> old) {
    super.didUpdateWidget(old);
    CbFieldMessage.announceChange(context, old.error, widget.error);
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final int delta;
    if (key == LogicalKeyboardKey.arrowDown || key == (rtl ? LogicalKeyboardKey.arrowLeft : LogicalKeyboardKey.arrowRight)) {
      delta = 1;
    } else if (key == LogicalKeyboardKey.arrowUp || key == (rtl ? LogicalKeyboardKey.arrowRight : LogicalKeyboardKey.arrowLeft)) {
      delta = -1;
    } else {
      return KeyEventResult.ignored;
    }
    final from = focusNodes.indexWhere((n) => n.hasFocus);
    if (from < 0) return KeyEventResult.ignored;
    final count = widget.options.length;
    for (var step = 1; step <= count; step++) {
      final i = (from + delta * step) % count;
      if (_enabledAt(i)) {
        focusNodes[i].requestFocus();
        widget.onChanged!(widget.options[i].value);
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    syncFocusNodes(widget.options.length);
    syncTabStop(_tabStop);
    final c = context.cb;
    final hasError = widget.error != null;
    final radios = [
      for (var i = 0; i < widget.options.length; i++)
        CbRadio<T>(
          value: widget.options[i].value,
          groupValue: widget.value,
          onChanged: _enabledAt(i) ? widget.onChanged : null,
          label: widget.options[i].label,
          description: widget.options[i].description,
          error: hasError,
          focusNode: focusNodes[i],
        ),
    ];
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: [?widget.label, if (widget.optional) CbFieldLabel.optionalMarker(context), ?widget.error ?? widget.helper].join(', '),
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onKeyEvent: _onKey,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          if (widget.label != null) CbFieldLabel(widget.label!, optional: widget.optional, enabled: widget.onChanged != null),
          if (widget.helper != null)
            ExcludeSemantics(
              child: Padding(
                padding: const EdgeInsets.only(bottom: CbSpace.s100),
                child: Text(widget.helper!, style: CbType.paragraphSmall.copyWith(color: c.contentSecondary)),
              ),
            ),
          if (widget.axis == Axis.vertical)
            ...radios
          else
            Wrap(spacing: CbSpace.s400, children: [for (final r in radios) IntrinsicWidth(child: r)]),
          if (hasError) CbFieldMessage(status: CbFieldStatus.error, message: widget.error),
        ]),
      ),
    );
  }
}
