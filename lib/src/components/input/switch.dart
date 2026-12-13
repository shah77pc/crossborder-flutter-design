import 'package:flutter/material.dart';

import '../../foundation/interaction.dart';
import '../../foundation/theme.dart';
import '../../foundation/tokens.dart';

// Track and thumb of the switch. No token covers them: a 40x24 track keeps the thumb 20px (the
// icon size) with 2px of air, and the whole control sits in a 44px target.
const double _trackWidth = 40;
const double _trackHeight = 24;
const double _thumb = 20;

/// An on/off setting that takes effect at once: "Accept Bitcoin at checkout", "Notify me of new
/// messages". Use a checkbox instead when the choice is submitted with a form.
///
/// The whole row is one control: tap, Enter or Space flips it. Off is an outlined track with a
/// `contentSecondary` thumb at the start; on is an `accent` track with a `contentOnAccent` thumb at
/// the end carrying a check, so the state never depends on color alone. The thumb slides over
/// `CbDuration.fast` with `CbEasing.standard` (instant under reduced motion). Spoken as a switch
/// with its label and on/off state.
class CbSwitch extends StatelessWidget {
  /// Creates a switch. [onChanged] null shows the disabled state.
  const CbSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.label,
    this.description,
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
  });

  /// Whether the setting is on.
  final bool value;

  /// Called with the new value. Null shows the disabled state.
  final ValueChanged<bool>? onChanged;

  /// Name shown at the start of the row: "Accept Bitcoin" / "Aceptar Bitcoin". The switch sits at
  /// the end, so long Spanish labels wrap without pushing it.
  final String? label;

  /// Second line explaining the effect: "Guests can pay with Bitcoin at checkout." /
  /// "Los huéspedes pueden pagar con Bitcoin al reservar."
  final String? description;

  /// Spoken name when there is no visible [label].
  final String? semanticLabel;

  /// Focus node; one is created when omitted.
  final FocusNode? focusNode;

  /// Focuses the switch when it is first built.
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final enabled = onChanged != null;
    return CbPressable(
      onPressed: enabled ? () => onChanged!(!value) : null,
      semanticLabel: [?(semanticLabel ?? label), ?description].join(', '),
      toggled: value,
      button: false,
      excludeSemantics: true,
      focusNode: focusNode,
      autofocus: autofocus,
      borderRadius: BorderRadius.circular(CbRadius.r200),
      centered: label == null,
      builder: (context, s) {
        final c = context.cb;
        final track = _Track(value: value, interaction: s);
        if (label == null) return SizedBox(height: CbSize.touchTarget, child: Center(child: track));
        return ConstrainedBox(
          constraints: const BoxConstraints(minHeight: CbSize.touchTarget),
          child: Row(children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: CbSpace.s200),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  Text(label!, style: CbType.labelMedium.copyWith(color: enabled ? c.contentPrimary : c.contentDisabled)),
                  if (description != null)
                    Text(description!, style: CbType.paragraphSmall.copyWith(color: enabled ? c.contentSecondary : c.contentDisabled)),
                ]),
              ),
            ),
            const SizedBox(width: CbSpace.s400),
            track,
          ]),
        );
      },
    );
  }
}

class _Track extends StatelessWidget {
  const _Track({required this.value, required this.interaction});

  final bool value;
  final CbInteraction interaction;

  @override
  Widget build(BuildContext context) {
    final c = context.cb;
    final s = interaction;
    final active = s.hovered || s.pressed;
    final Color fill;
    final Color edge;
    final Color thumb;
    if (!s.enabled) {
      fill = value ? c.contentDisabled : c.fieldFillDisabled;
      edge = value ? c.contentDisabled : c.borderSubtle;
      thumb = value ? c.fieldFillDisabled : c.contentDisabled;
    } else if (value) {
      fill = active ? c.accentHover : c.accent;
      edge = fill;
      thumb = c.contentOnAccent;
    } else {
      fill = active ? c.fieldFillHover : c.fieldFill;
      edge = active ? c.borderInputHover : c.borderInput;
      thumb = active ? c.contentPrimary : c.contentSecondary;
    }
    final duration = context.cbDuration(CbDuration.fast);
    return AnimatedContainer(
      duration: duration,
      curve: CbEasing.standard,
      width: _trackWidth,
      height: _trackHeight,
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(CbRadius.pill),
        border: Border.all(color: edge, width: CbStroke.hairline),
      ),
      child: AnimatedAlign(
        duration: duration,
        curve: CbEasing.standard,
        alignment: value ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
        child: Padding(
          // Centers the 20px thumb inside the 24px track, net of the 1px edge.
          padding: const EdgeInsets.all((_trackHeight - _thumb) / 2 - CbStroke.hairline),
          child: AnimatedContainer(
            duration: duration,
            curve: CbEasing.standard,
            width: _thumb,
            height: _thumb,
            decoration: BoxDecoration(color: thumb, shape: BoxShape.circle),
            child: value ? Icon(Icons.check_rounded, size: CbSize.iconSmall, color: s.enabled ? c.accent : c.contentDisabled) : null,
          ),
        ),
      ),
    );
  }
}
