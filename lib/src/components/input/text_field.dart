import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/locale.dart';
import '../../foundation/theme.dart';
import '../../foundation/tokens.dart';
import 'field.dart';

/// A text input with a label, helper line, validation states, leading and trailing enhancers, a
/// clear button, a character counter, password reveal, a loading state and a multiline variant.
///
/// The state shown follows [error], then [valid], then focus and hover. A screen reader hears one
/// field: its [label] (or [semanticLabel]), the value, and the error or helper text as its hint;
/// a new [error] is also announced politely when it appears.
class CbTextField extends StatefulWidget {
  /// Creates a text field. Pass [controller] for controlled use, or [initialValue] and
  /// [onChanged] for uncontrolled use.
  const CbTextField({
    super.key,
    this.controller,
    this.initialValue,
    this.focusNode,
    this.label,
    this.optional = false,
    this.placeholder,
    this.helper,
    this.error,
    this.valid = false,
    this.leadingIcon,
    this.prefixText,
    this.suffixText,
    this.trailing,
    this.clearable = false,
    this.obscure = false,
    this.maxLength,
    this.minLines = 1,
    this.maxLines = 1,
    this.enabled = true,
    this.readOnly = false,
    this.loading = false,
    this.size = CbFieldSize.medium,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.inputFormatters,
    this.autofillHints,
    this.onChanged,
    this.onSubmitted,
    this.onTap,
    this.semanticLabel,
    this.autofocus = false,
  }) : assert(controller == null || initialValue == null, 'Pass either controller or initialValue.');

  /// Text controller for controlled use; one is created when omitted.
  final TextEditingController? controller;

  /// Starting text when no [controller] is given.
  final String? initialValue;

  /// Focus node; one is created when omitted.
  final FocusNode? focusNode;

  /// Label above the box: "Email" / "Correo electrónico". Keep it visible; placeholders are not
  /// labels.
  final String? label;

  /// Appends "(optional)" / "(opcional)" to the label. Mark the few optional fields, not the
  /// many required ones.
  final bool optional;

  /// Example shown while empty: "name@example.com". Never repeats the label.
  final String? placeholder;

  /// Helper line under the box: format hints, why it is needed.
  final String? helper;

  /// Error message; shows the error state. Say what is wrong and how to fix it.
  final String? error;

  /// Shows the success state: a 2px `positive` edge and a check.
  final bool valid;

  /// Leading 20px icon, e.g. `Icons.mail_rounded`.
  final IconData? leadingIcon;

  /// Leading text, e.g. "$" or "+52".
  final String? prefixText;

  /// Trailing text, e.g. "MXN" or "nights".
  final String? suffixText;

  /// A trailing widget, e.g. a 44px [CbFieldAction]; shown after the built-in actions.
  final Widget? trailing;

  /// Shows a clear button while there is text and the field is editable.
  final bool clearable;

  /// Hides the text and adds a show/hide toggle (passwords).
  final bool obscure;

  /// Limits the length in characters and shows a counter.
  final int? maxLength;

  /// Minimum visible lines. More than one, or [maxLines] other than 1, makes a multiline box.
  final int minLines;

  /// Maximum visible lines before the field scrolls; null grows without limit.
  final int? maxLines;

  /// False shows the disabled state and ignores input.
  final bool enabled;

  /// Shows the value without allowing edits; it can still be focused, selected and copied.
  final bool readOnly;

  /// Shows a progress indicator at the end, e.g. while checking a code.
  final bool loading;

  /// Box height and text size.
  final CbFieldSize size;

  /// Keyboard shown on phones, e.g. [TextInputType.emailAddress].
  final TextInputType? keyboardType;

  /// Action key on the phone keyboard, e.g. [TextInputAction.next] inside a form.
  final TextInputAction? textInputAction;

  /// Automatic capitalization, e.g. [TextCapitalization.words] for names.
  final TextCapitalization textCapitalization;

  /// Extra formatters, applied before the [maxLength] limit.
  final List<TextInputFormatter>? inputFormatters;

  /// Autofill hints such as [AutofillHints.email].
  final Iterable<String>? autofillHints;

  /// Called on every edit, and with an empty string when the clear button is used.
  final ValueChanged<String>? onChanged;

  /// Called when the user submits from the keyboard.
  final ValueChanged<String>? onSubmitted;

  /// Called when the field is tapped, e.g. to open a picker from a [readOnly] field.
  final VoidCallback? onTap;

  /// Spoken name when there is no visible [label] (a search box, a composer).
  final String? semanticLabel;

  /// Focuses the field when it is first built.
  final bool autofocus;

  /// Whether this field shows more than one line.
  bool get multiline => minLines > 1 || maxLines != 1;

  @override
  State<CbTextField> createState() => _CbTextFieldState();
}

class _CbTextFieldState extends State<CbTextField> {
  TextEditingController? _ownController;
  FocusNode? _ownFocus;
  bool _reveal = false;

  TextEditingController get _controller =>
      widget.controller ?? (_ownController ??= TextEditingController(text: widget.initialValue));
  FocusNode get _focus => widget.focusNode ?? (_ownFocus ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _controller.addListener(_changed);
    _focus.addListener(_changed);
  }

  @override
  void didUpdateWidget(CbTextField old) {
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

  void _clear() {
    _controller.clear();
    widget.onChanged?.call('');
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.cb;
    final lang = context.cbLang;
    final status = widget.error != null
        ? CbFieldStatus.error
        : widget.valid
            ? CbFieldStatus.success
            : CbFieldStatus.none;
    final editable = widget.enabled && !widget.readOnly;
    final textStyle = widget.size.textStyle;
    final sideStyle = textStyle.copyWith(color: widget.enabled ? c.contentSecondary : c.contentDisabled);
    final length = _controller.text.characters.length;
    final counter = widget.maxLength == null ? null : '$length/${widget.maxLength}';
    final message = widget.error ?? widget.helper;

    final showClear = widget.clearable && editable && _controller.text.isNotEmpty;
    final trailingActions = <Widget>[
      if (widget.loading) const _FieldSpinner(),
      if (status == CbFieldStatus.success && !widget.loading)
        Padding(
          padding: const EdgeInsetsDirectional.only(start: CbSpace.s200),
          child: ExcludeSemantics(child: Icon(Icons.check_circle_rounded, size: CbSize.iconMedium, color: c.positive)),
        ),
      if (widget.suffixText != null)
        Padding(
          padding: const EdgeInsetsDirectional.only(start: CbSpace.s200),
          child: ExcludeSemantics(child: Text(widget.suffixText!, style: sideStyle)),
        ),
      if (showClear)
        CbFieldAction(
          icon: Icons.cancel_rounded,
          semanticLabel: const CbCopy('Clear', 'Borrar').resolve(lang),
          onPressed: _clear,
        ),
      if (widget.obscure)
        CbFieldAction(
          icon: _reveal ? Icons.visibility_off_rounded : Icons.visibility_rounded,
          semanticLabel: _reveal
              ? const CbCopy('Hide password', 'Ocultar contraseña').resolve(lang)
              : const CbCopy('Show password', 'Mostrar contraseña').resolve(lang),
          onPressed: widget.enabled ? () => setState(() => _reveal = !_reveal) : null,
        ),
      ?widget.trailing,
    ];
    final flushEnd = trailingActions.isNotEmpty && (trailingActions.last is CbFieldAction || widget.trailing != null);

    final name = [
      ?(widget.semanticLabel ?? widget.label),
      if (widget.optional) CbFieldLabel.optionalMarker(context),
    ].join(' ');
    final hint = [
      ?message,
      if (widget.maxLength != null)
        CbCopy('$length of ${widget.maxLength} characters', '$length de ${widget.maxLength} caracteres').resolve(lang),
    ].join('. ');

    final field = MergeSemantics(
      child: Semantics(
        label: name.isEmpty ? null : name,
        hint: hint.isEmpty ? null : hint,
        child: TextField(
          controller: _controller,
          focusNode: _focus,
          enabled: widget.enabled,
          readOnly: widget.readOnly,
          autofocus: widget.autofocus,
          obscureText: widget.obscure && !_reveal,
          enableSuggestions: !widget.obscure,
          autocorrect: !widget.obscure,
          keyboardType: widget.multiline ? TextInputType.multiline : widget.keyboardType,
          textInputAction: widget.textInputAction,
          textCapitalization: widget.textCapitalization,
          autofillHints: widget.enabled ? widget.autofillHints : null,
          minLines: widget.obscure ? 1 : widget.minLines,
          maxLines: widget.obscure ? 1 : widget.maxLines,
          inputFormatters: [
            ...?widget.inputFormatters,
            if (widget.maxLength != null) LengthLimitingTextInputFormatter(widget.maxLength),
          ],
          onChanged: widget.onChanged,
          onSubmitted: widget.onSubmitted,
          onTap: widget.onTap,
          style: textStyle.copyWith(color: widget.enabled ? c.contentPrimary : c.contentDisabled),
          cursorColor: c.contentPrimary,
          decoration: InputDecoration.collapsed(
            hintText: widget.placeholder,
            hintStyle: textStyle.copyWith(color: widget.enabled ? c.contentPlaceholder : c.contentDisabled),
          ),
        ),
      ),
    );

    final box = GestureDetector(
      // Taps on the box's padding focus the input, as they would on the web.
      behavior: HitTestBehavior.translucent,
      onTap: widget.enabled ? _focus.requestFocus : null,
      child: CbFieldBox(
        focused: _focus.hasFocus && !widget.readOnly,
        status: status,
        enabled: widget.enabled,
        readOnly: widget.readOnly,
        size: widget.size,
        multiline: widget.multiline,
        flushEnd: flushEnd,
        child: Row(
          crossAxisAlignment: widget.multiline ? CrossAxisAlignment.start : CrossAxisAlignment.center,
          children: [
            if (widget.leadingIcon != null) ...[
              ExcludeSemantics(
                child: Icon(widget.leadingIcon, size: CbSize.iconMedium, color: widget.enabled ? c.contentSecondary : c.contentDisabled),
              ),
              const SizedBox(width: CbSpace.s200),
            ],
            if (widget.prefixText != null) ...[
              ExcludeSemantics(child: Text(widget.prefixText!, style: sideStyle)),
              const SizedBox(width: CbSpace.s100),
            ],
            Expanded(child: field),
            ...trailingActions,
          ],
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.label != null) CbFieldLabel(widget.label!, optional: widget.optional, enabled: widget.enabled),
        box,
        if (message != null || counter != null)
          CbFieldMessage(status: status == CbFieldStatus.error ? status : CbFieldStatus.none, message: message, counter: counter, enabled: widget.enabled),
      ],
    );
  }
}

// The busy indicator's box and stroke inside a field: icon-sized, thin.
const double _spinnerStroke = 2;

/// A 20px busy indicator for the end of a field. Under reduced motion it holds still as a
/// three-quarter ring. Spoken as "Loading" / "Cargando".
class _FieldSpinner extends StatelessWidget {
  const _FieldSpinner();

  @override
  Widget build(BuildContext context) {
    final c = context.cb;
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: CbSpace.s200),
      child: Semantics(
        label: const CbCopy('Loading', 'Cargando').of(context),
        child: SizedBox.square(
          dimension: CbSize.iconMedium,
          child: CircularProgressIndicator(
            value: context.cbReduceMotion ? 0.75 : null,
            strokeWidth: _spinnerStroke,
            color: c.contentSecondary,
            backgroundColor: c.borderSubtle,
          ),
        ),
      ),
    );
  }
}
