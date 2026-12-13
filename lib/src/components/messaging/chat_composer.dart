import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/format.dart';
import '../../foundation/locale.dart';
import '../../foundation/theme.dart';
import '../../foundation/tokens.dart';
import '../action/icon_button.dart';
import '../input/text_field.dart';

// The box grows to this many lines, then scrolls.
const int _maxVisibleLines = 5;

// The counter appears once the draft passes this share of the limit.
const double _counterFrom = 0.9;

const _copyPlaceholder = CbCopy('Write a message…', 'Escribe un mensaje…');
const _copyMessage = CbCopy('Message', 'Mensaje');
const _copySend = CbCopy('Send message', 'Enviar mensaje');
const _copyLimit = CbCopy('Message limit reached', 'Llegaste al límite del mensaje');

/// Caps text at [max] UTF-16 code units, the unit servers written in JavaScript count, without
/// splitting a surrogate pair (so an emoji is never cut in half).
class _CodeUnitLimit extends TextInputFormatter {
  const _CodeUnitLimit(this.max);

  final int max;

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    if (newValue.text.length <= max) return newValue;
    var end = max;
    final unit = newValue.text.codeUnitAt(end - 1);
    if (unit >= 0xD800 && unit <= 0xDBFF) end--;
    final text = newValue.text.substring(0, end);
    return TextEditingValue(text: text, selection: TextSelection.collapsed(offset: text.length));
  }
}

/// The message box and send button at the bottom of a conversation.
///
/// Enter sends and Shift+Enter starts a new line; while an input method is composing (Japanese,
/// Chinese, accented letters on some keyboards) Enter confirms the composition instead of sending.
/// The box grows to five lines, then scrolls. Send is disabled while the draft is blank or a send
/// is in flight, and turns brass (signature) once there is text. Text is capped at [maxLength]
/// UTF-16 code units, with a counter from 90% of the limit.
///
/// Pass [controller] to own the draft (to prefill it, or to keep it after a failed send). Without
/// one the composer keeps its own and clears it after each send.
class CbChatComposer extends StatefulWidget {
  /// Creates the composer; [onSend] null disables it.
  const CbChatComposer({
    super.key,
    required this.onSend,
    this.controller,
    this.focusNode,
    this.placeholder,
    this.maxLength = 2000,
    this.sending = false,
    this.leading,
    this.autofocus = false,
  });

  /// Called with the draft when the guest or staff member sends. Null disables the composer.
  final ValueChanged<String>? onSend;

  /// The draft, for controlled use.
  final TextEditingController? controller;

  /// Focus of the text box, e.g. to focus it when the chat panel opens.
  final FocusNode? focusNode;

  /// Shown while empty; defaults to "Write a message…" / "Escribe un mensaje…".
  final String? placeholder;

  /// Most UTF-16 code units a message may have.
  final int maxLength;

  /// A send is in flight: the send button is disabled, typing continues.
  final bool sending;

  /// A control before the box, such as an attach button.
  final Widget? leading;

  /// Focuses the box on first build.
  final bool autofocus;

  @override
  State<CbChatComposer> createState() => _CbChatComposerState();
}

class _CbChatComposerState extends State<CbChatComposer> {
  TextEditingController? _own;

  TextEditingController get _controller => widget.controller ?? (_own ??= TextEditingController());

  @override
  void initState() {
    super.initState();
    _controller.addListener(_changed);
  }

  @override
  void didUpdateWidget(CbChatComposer old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      (old.controller ?? _own)?.removeListener(_changed);
      _controller.addListener(_changed);
    }
  }

  @override
  void dispose() {
    (widget.controller ?? _own)?.removeListener(_changed);
    _own?.dispose();
    super.dispose();
  }

  void _changed() => setState(() {});

  bool get _hasText => _controller.text.trim().isNotEmpty;

  bool get _canSend => _hasText && !widget.sending && widget.onSend != null;

  void _submit() {
    if (!_canSend) return;
    widget.onSend!(_controller.text);
    _own?.clear();
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key != LogicalKeyboardKey.enter && key != LogicalKeyboardKey.numpadEnter) return KeyEventResult.ignored;
    if (HardwareKeyboard.instance.isShiftPressed || _controller.value.composing.isValid) return KeyEventResult.ignored;
    _submit();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.cb;
    final lang = context.cbLang;
    final length = _controller.text.length;
    final showCounter = length >= widget.maxLength * _counterFrom;
    final atLimit = length >= widget.maxLength;
    final enabled = widget.onSend != null;
    final leading = widget.leading;

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        if (leading != null) ...[leading, const SizedBox(width: CbSpace.s200)],
        Expanded(
          // Enter reaches this handler from the text box below it; it never takes focus itself.
          child: Focus(
            canRequestFocus: false,
            skipTraversal: true,
            includeSemantics: false,
            onKeyEvent: _onKey,
            child: CbTextField(
              controller: _controller,
              focusNode: widget.focusNode,
              placeholder: widget.placeholder ?? _copyPlaceholder.resolve(lang),
              semanticLabel: _copyMessage.resolve(lang),
              minLines: 1,
              maxLines: _maxVisibleLines,
              enabled: enabled,
              keyboardType: TextInputType.multiline,
              textInputAction: TextInputAction.newline,
              textCapitalization: TextCapitalization.sentences,
              inputFormatters: [_CodeUnitLimit(widget.maxLength)],
              autofocus: widget.autofocus,
            ),
          ),
        ),
        const SizedBox(width: CbSpace.s200),
        // Centered on a one-line box: the 44px button sits inside the 48px field height.
        Padding(
          padding: const EdgeInsets.only(bottom: (CbSize.controlMedium - CbSize.touchTarget) / 2),
          child: CbIconButton(
            icon: Icons.send_rounded,
            semanticLabel: _copySend.resolve(lang),
            kind: _hasText ? CbIconButtonKind.signature : CbIconButtonKind.primary,
            onPressed: _canSend ? _submit : null,
          ),
        ),
      ]),
      if (showCounter) ...[
        const SizedBox(height: CbSpace.s100),
        Semantics(
          liveRegion: atLimit,
          label: atLimit ? _copyLimit.resolve(lang) : null,
          child: Text(
            '${CbFormat.number(lang, length)} / ${CbFormat.number(lang, widget.maxLength)}',
            textAlign: TextAlign.end,
            style: CbType.tabular(CbType.paragraphXsmall).copyWith(color: atLimit ? c.negative : c.contentSecondary),
          ),
        ),
      ],
    ]);
  }
}
