import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/locale.dart';
import '../../foundation/tokens.dart';
import 'field.dart';
import 'select.dart';
import 'text_field.dart';

/// A country calling code for [CbPhoneField].
@immutable
class CbDialCode {
  /// Creates a calling code.
  const CbDialCode(this.iso, this.dial, this.nameEn, this.nameEs);

  /// ISO 3166 country code: "MX".
  final String iso;

  /// Calling code with its plus sign: "+52".
  final String dial;

  /// English country name.
  final String nameEn;

  /// Spanish country name.
  final String nameEs;

  /// The country name in [lang].
  String name(CbLang lang) => lang == CbLang.es ? nameEs : nameEn;

  /// United States, +1.
  static const us = CbDialCode('US', '+1', 'United States', 'Estados Unidos');

  /// Mexico, +52.
  static const mx = CbDialCode('MX', '+52', 'Mexico', 'México');

  /// Canada, +1.
  static const ca = CbDialCode('CA', '+1', 'Canada', 'Canadá');

  /// The two countries CrossBorder guests come from, US first.
  static const defaults = [us, mx];

  @override
  bool operator ==(Object other) => other is CbDialCode && other.iso == iso && other.dial == dial;

  @override
  int get hashCode => Object.hash(iso, dial);
}

// Width of the dial-code picker: "+52" and the chevron at the field insets.
const double _dialWidth = 112;

// Longest phone number the field accepts, with spaces and punctuation.
const int _maxPhoneLength = 24;

/// A phone number input with a country calling-code picker: WhatsApp sign-in, guest contact.
///
/// The picker is a [CbSelect] of [countries] (US +1 and Mexico +52 by default; menu rows show
/// "Mexico" with "+52" beside it, the closed picker just "+52"), the number a [CbTextField] with
/// the phone keyboard and national-number autofill. Digits, spaces and `+ ( ) - .` are kept;
/// anything else typed or pasted is dropped. A screen reader hears two controls: "Country code,
/// Mexico (+52)" and the field's [label].
class CbPhoneField extends StatefulWidget {
  /// Creates a phone field. Pass [country] and [onCountryChanged] to control the country.
  const CbPhoneField({
    super.key,
    this.controller,
    this.focusNode,
    this.country,
    this.onCountryChanged,
    this.countries = CbDialCode.defaults,
    this.label,
    this.placeholder,
    this.helper,
    this.error,
    this.enabled = true,
    this.size = CbFieldSize.medium,
    this.textInputAction,
    this.autofocus = false,
    this.onChanged,
    this.onSubmitted,
  });

  /// Controller of the national number; one is created when omitted.
  final TextEditingController? controller;

  /// Focus node of the number input.
  final FocusNode? focusNode;

  /// The selected calling code; null starts at the first of [countries] and keeps the choice
  /// internally.
  final CbDialCode? country;

  /// Called when the user picks another calling code.
  final ValueChanged<CbDialCode>? onCountryChanged;

  /// The calling codes offered, in menu order.
  final List<CbDialCode> countries;

  /// Label above the row: "WhatsApp number" / "Número de WhatsApp".
  final String? label;

  /// Example shown while empty: "818 791 8189".
  final String? placeholder;

  /// Helper under the number: "We'll send a 6-digit code." / "Te enviaremos un código de 6 dígitos."
  final String? helper;

  /// Error under the number: "Enter a 10-digit number" / "Escribe un número de 10 dígitos".
  final String? error;

  /// False disables both controls.
  final bool enabled;

  /// Height of both controls.
  final CbFieldSize size;

  /// Action key on the phone keyboard, e.g. [TextInputAction.send].
  final TextInputAction? textInputAction;

  /// Focuses the number input when it is first built.
  final bool autofocus;

  /// Called with the number on every edit.
  final ValueChanged<String>? onChanged;

  /// Called when the user submits from the keyboard.
  final ValueChanged<String>? onSubmitted;

  @override
  State<CbPhoneField> createState() => _CbPhoneFieldState();
}

class _CbPhoneFieldState extends State<CbPhoneField> {
  late CbDialCode _country = widget.country ?? widget.countries.first;

  CbDialCode get _current => widget.country ?? _country;

  void _pick(CbDialCode code) {
    setState(() => _country = code);
    widget.onCountryChanged?.call(code);
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.cbLang;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      if (widget.label != null) CbFieldLabel(widget.label!, enabled: widget.enabled),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(
          width: _dialWidth,
          child: CbSelect<CbDialCode>(
            semanticLabel: const CbCopy('Country code', 'Código de país').resolve(lang),
            options: [
              for (final code in widget.countries)
                CbSelectOption(code, '${code.name(lang)} (${code.dial})', shortLabel: code.dial),
            ],
            value: _current,
            onChanged: widget.enabled ? _pick : null,
            size: widget.size,
            menuWidth: CbSpace.s1600 * 4,
          ),
        ),
        const SizedBox(width: CbSpace.s200),
        Expanded(
          child: CbTextField(
            controller: widget.controller,
            focusNode: widget.focusNode,
            semanticLabel: widget.label ?? const CbCopy('Phone number', 'Número de teléfono').resolve(lang),
            placeholder: widget.placeholder,
            helper: widget.helper,
            error: widget.error,
            enabled: widget.enabled,
            size: widget.size,
            autofocus: widget.autofocus,
            keyboardType: TextInputType.phone,
            textInputAction: widget.textInputAction,
            autofillHints: const [AutofillHints.telephoneNumberNational],
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9 +()\-.]')),
              LengthLimitingTextInputFormatter(_maxPhoneLength),
            ],
            onChanged: widget.onChanged,
            onSubmitted: widget.onSubmitted,
          ),
        ),
      ]),
    ]);
  }
}
