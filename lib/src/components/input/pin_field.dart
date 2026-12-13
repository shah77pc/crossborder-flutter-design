import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/locale.dart';
import '../../foundation/theme.dart';
import '../../foundation/tokens.dart';
import 'field.dart';

// Width of one code box. No token covers it: square with the 48px field height reads as one
// character slot and fits six boxes plus gaps in a 320px phone column.
const double _boxWidth = 44;

/// A one-time code input of 4 to 8 boxes: the WhatsApp sign-in code, a booking PIN.
///
/// One real text input sits over the boxes, so paste, SMS and password-manager autofill and the
/// phone's number pad all work; only digits are kept, so "Your code is 482 913" pastes as
/// 482913. The box that will take the next digit shows the focus edge. [onCompleted] fires once
/// every box is filled. A screen reader hears one field ("Code, 6 digits") with the digits typed
/// so far; an [error] is part of its hint and is announced when it appears.
class CbPinField extends StatefulWidget {
  /// Creates a code field of [length] boxes.
  const CbPinField({
    super.key,
    this.length = 6,
    this.controller,
    this.focusNode,
    this.label,
    this.helper,
    this.error,
    this.obscure = false,
    this.enabled = true,
    this.autofocus = false,
    this.onChanged,
    this.onCompleted,
  }) : assert(length >= 4 && length <= 8, 'Codes have 4 to 8 digits.');

  /// Number of digits.
  final int length;

  /// Text controller for controlled use; one is created when omitted.
  final TextEditingController? controller;

  /// Focus node; one is created when omitted.
  final FocusNode? focusNode;

  /// Label above the boxes: "Code" / "Código".
  final String? label;

  /// Helper under the boxes: "We sent it on WhatsApp to +1 818 791 8189." /
  /// "Te lo enviamos por WhatsApp al +1 818 791 8189."
  final String? helper;

  /// Error message; draws every box in `negative`: "That code didn't work. Try again." /
  /// "Ese código no funcionó. Inténtalo de nuevo."
  final String? error;

  /// Shows dots instead of digits (a reusable PIN, not a one-time code).
  final bool obscure;

  /// False shows the disabled state, e.g. while the code is being checked.
  final bool enabled;

  /// Focuses the field when it is first built.
  final bool autofocus;

  /// Called with the digits on every change.
  final ValueChanged<String>? onChanged;

  /// Called with the code once all [length] digits are in. It fires again only for a different
  /// code, or after the field was incomplete in between (the person retyped it); pasting the same
  /// complete code twice does not verify twice.
  final ValueChanged<String>? onCompleted;

  @override
  State<CbPinField> createState() => _CbPinFieldState();
}

class _CbPinFieldState extends State<CbPinField> {
  TextEditingController? _ownController;
  FocusNode? _ownFocus;
  // The last code reported through onCompleted; cleared when the field becomes incomplete.
  String? _completed;

  TextEditingController get _controller => widget.controller ?? (_ownController ??= TextEditingController());
  FocusNode get _focus => widget.focusNode ?? (_ownFocus ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _controller.addListener(_changed);
    _focus.addListener(_changed);
  }

  @override
  void didUpdateWidget(CbPinField old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      (old.controller ?? _ownController)?.removeListener(_changed);
      _controller.addListener(_changed);
    }
    if (old.focusNode != widget.focusNode) {
      (old.focusNode ?? _ownFocus)?.removeListener(_changed);
      _focus.addListener(_changed);
    }
    CbFieldMessage.announceChange(context, old.error, widget.error);
  }

  void _changed() => setState(() {});

  @override
  void dispose() {
    _controller.removeListener(_changed);
    _focus.removeListener(_changed);
    _ownController?.dispose();
    _ownFocus?.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    widget.onChanged?.call(value);
    if (value.length < widget.length) {
      _completed = null;
    } else if (value != _completed) {
      _completed = value;
      widget.onCompleted?.call(value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.cb;
    final lang = context.cbLang;
    final text = _controller.text;
    final focused = _focus.hasFocus;
    final status = widget.error != null ? CbFieldStatus.error : CbFieldStatus.none;
    final style = CbType.tabular(CbType.headingMedium).copyWith(color: widget.enabled ? c.contentPrimary : c.contentDisabled);
    final digits = CbCopy('${widget.length} digits', '${widget.length} dígitos').resolve(lang);
    final name = [widget.label ?? const CbCopy('Code', 'Código').resolve(lang), digits].join(', ');

    final boxes = Row(mainAxisSize: MainAxisSize.min, children: [
      for (var i = 0; i < widget.length; i++) ...[
        if (i > 0) SizedBox(width: i == widget.length ~/ 2 && widget.length >= 6 ? CbSpace.s400 : CbSpace.s200),
        SizedBox(
          width: _boxWidth,
          child: CbFieldBox(
            // The next empty box (or the last one when full) shows where typing lands.
            focused: focused && (i == text.length || (text.length == widget.length && i == widget.length - 1)),
            status: status,
            enabled: widget.enabled,
            child: Center(
              child: Text(
                i < text.length ? (widget.obscure ? '•' : text[i]) : '',
                style: style,
              ),
            ),
          ),
        ),
      ],
    ]);

    // The real input covers the boxes: invisible text and caret, but it takes taps, keys, paste
    // and autofill, and carries the field's semantics.
    final input = Positioned.fill(
      child: MergeSemantics(
        child: Semantics(
          label: name,
          hint: widget.error ?? widget.helper,
          child: TextField(
            controller: _controller,
            focusNode: _focus,
            enabled: widget.enabled,
            autofocus: widget.autofocus,
            obscureText: widget.obscure,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            autofillHints: widget.enabled ? const [AutofillHints.oneTimeCode] : null,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(widget.length)],
            enableInteractiveSelection: false,
            showCursor: false,
            cursorColor: Colors.transparent,
            style: const TextStyle(color: Colors.transparent, fontSize: 1),
            decoration: const InputDecoration.collapsed(hintText: null),
            onChanged: _onChanged,
          ),
        ),
      ),
    );

    return Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      if (widget.label != null) CbFieldLabel(widget.label!, enabled: widget.enabled),
      Stack(children: [ExcludeSemantics(child: boxes), input]),
      if (widget.error != null || widget.helper != null)
        CbFieldMessage(status: status, message: widget.error ?? widget.helper, enabled: widget.enabled),
    ]);
  }
}
