import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/interaction.dart';
import '../../foundation/locale.dart';
import '../../foundation/theme.dart';
import '../../foundation/tokens.dart';
import '../surfaces/popover.dart';
import 'field.dart';
import 'text_field.dart';

/// One suggestion under a [CbSearchField].
@immutable
class CbSearchSuggestion {
  /// Creates a suggestion.
  const CbSearchSuggestion({required this.label, this.description, this.icon, this.value});

  /// Visible text: "Sample apartment" / "Departamento de ejemplo".
  final String label;

  /// Second line: "2 bedrooms · a sample building".
  final String? description;

  /// Leading 20px icon: a home, a place, a recent search.
  final IconData? icon;

  /// Anything the app needs back, e.g. the home id.
  final Object? value;
}

/// A search box with an optional suggestion list: the header search over homes, the admin inbox
/// filter. It is a [CbTextField] with a search glyph, a clear button and the search key, plus a
/// combobox menu when [suggestions] is not empty.
///
/// Focus stays in the box. While suggestions show, Arrow Down and Arrow Up move the highlight,
/// Enter picks the highlighted one (otherwise it submits the query), Escape closes the list and a
/// second Escape clears the box. The number of suggestions is announced politely as it changes.
class CbSearchField extends StatefulWidget {
  /// Creates a search field.
  const CbSearchField({
    super.key,
    this.controller,
    this.focusNode,
    this.placeholder,
    this.semanticLabel,
    this.suggestions = const [],
    this.onChanged,
    this.onSubmitted,
    this.onClear,
    this.onSuggestionSelected,
    this.loading = false,
    this.enabled = true,
    this.size = CbFieldSize.medium,
    this.autofocus = false,
  });

  /// Text controller for controlled use; one is created when omitted.
  final TextEditingController? controller;

  /// Focus node; one is created when omitted.
  final FocusNode? focusNode;

  /// Shown while empty. Defaults to "Search homes" / "Buscar departamentos".
  final String? placeholder;

  /// Spoken name. Defaults to "Search" / "Buscar".
  final String? semanticLabel;

  /// Suggestions for the current text; an empty list hides the menu.
  final List<CbSearchSuggestion> suggestions;

  /// Called on every edit; filter or fetch [suggestions] here.
  final ValueChanged<String>? onChanged;

  /// Called with the query when the user presses Enter with no suggestion highlighted.
  final ValueChanged<String>? onSubmitted;

  /// Called after the clear button or a second Escape empties the box.
  final VoidCallback? onClear;

  /// Called when the user picks a suggestion; the menu closes.
  final ValueChanged<CbSearchSuggestion>? onSuggestionSelected;

  /// Shows a progress indicator while results load.
  final bool loading;

  /// False shows the disabled state.
  final bool enabled;

  /// Box height and text size.
  final CbFieldSize size;

  /// Focuses the box when it is first built.
  final bool autofocus;

  @override
  State<CbSearchField> createState() => _CbSearchFieldState();
}

class _CbSearchFieldState extends State<CbSearchField> {
  final _menu = CbPopoverController();
  TextEditingController? _ownController;
  FocusNode? _ownFocus;
  int _highlight = -1;

  TextEditingController get _controller => widget.controller ?? (_ownController ??= TextEditingController());
  FocusNode get _focus => widget.focusNode ?? (_ownFocus ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _focus.addListener(_sync);
    WidgetsBinding.instance.addPostFrameCallback((_) => _sync());
  }

  @override
  void didUpdateWidget(CbSearchField old) {
    super.didUpdateWidget(old);
    if (old.focusNode != widget.focusNode) {
      (old.focusNode ?? _ownFocus)?.removeListener(_sync);
      _focus.addListener(_sync);
    }
    if (old.suggestions != widget.suggestions) {
      _highlight = -1;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _sync();
        if (_focus.hasFocus && _controller.text.isNotEmpty) {
          final n = widget.suggestions.length;
          cbAnnounce(
            context,
            n == 0
                ? const CbCopy('No suggestions', 'Sin sugerencias').of(context)
                : CbCopy('$n suggestions', '$n sugerencias').of(context),
          );
        }
      });
    }
  }

  @override
  void dispose() {
    _focus.removeListener(_sync);
    _menu.dispose();
    _ownController?.dispose();
    _ownFocus?.dispose();
    super.dispose();
  }

  // The menu shows while the box has focus and there is something to suggest.
  void _sync() {
    if (!mounted) return;
    final show = _focus.hasFocus && widget.enabled && widget.suggestions.isNotEmpty;
    if (show) {
      _menu.open();
    } else {
      _menu.close();
    }
    setState(() {});
  }

  void _pick(int i) {
    final s = widget.suggestions[i];
    _menu.close();
    widget.onSuggestionSelected?.call(s);
  }

  void _clear() {
    _controller.clear();
    widget.onChanged?.call('');
    widget.onClear?.call();
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    final n = widget.suggestions.length;
    if (key == LogicalKeyboardKey.escape) {
      if (_menu.isOpen) return KeyEventResult.ignored; // The popover closes itself.
      if (_controller.text.isNotEmpty) {
        _clear();
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }
    if (n == 0 || (key != LogicalKeyboardKey.arrowDown && key != LogicalKeyboardKey.arrowUp)) return KeyEventResult.ignored;
    if (!_menu.isOpen) _menu.open();
    setState(() {
      final delta = key == LogicalKeyboardKey.arrowDown ? 1 : -1;
      _highlight = _highlight < 0 ? (delta > 0 ? 0 : n - 1) : (_highlight + delta) % n;
    });
    return KeyEventResult.handled;
  }

  void _submitted(String value) {
    if (_menu.isOpen && _highlight >= 0 && _highlight < widget.suggestions.length) {
      _pick(_highlight);
    } else {
      widget.onSubmitted?.call(value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.cbLang;
    final field = Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: _onKey,
      child: CbTextField(
        controller: _controller,
        focusNode: _focus,
        placeholder: widget.placeholder ?? const CbCopy('Search homes', 'Buscar departamentos').resolve(lang),
        semanticLabel: widget.semanticLabel ?? const CbCopy('Search', 'Buscar').resolve(lang),
        leadingIcon: Icons.search_rounded,
        clearable: true,
        loading: widget.loading,
        enabled: widget.enabled,
        size: widget.size,
        autofocus: widget.autofocus,
        keyboardType: TextInputType.text,
        textInputAction: TextInputAction.search,
        onChanged: (value) {
          widget.onChanged?.call(value);
          if (value.isEmpty) widget.onClear?.call();
        },
        onSubmitted: _submitted,
      ),
    );
    return CbPopover(
      controller: _menu,
      matchAnchorWidth: true,
      takeFocus: false,
      padding: const EdgeInsets.symmetric(vertical: CbSpace.s200),
      semanticLabel: const CbCopy('Suggestions', 'Sugerencias').resolve(lang),
      onClosed: () => setState(() => _highlight = -1),
      contentBuilder: (context) => SingleChildScrollView(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          for (var i = 0; i < widget.suggestions.length; i++)
            _SuggestionRow(
              suggestion: widget.suggestions[i],
              highlighted: i == _highlight,
              onPressed: () => _pick(i),
              onHover: () => setState(() => _highlight = i),
            ),
        ]),
      ),
      child: field,
    );
  }
}

/// A 44px suggestion row, out of the Tab order (the box keeps focus).
class _SuggestionRow extends StatelessWidget {
  const _SuggestionRow({required this.suggestion, required this.highlighted, required this.onPressed, required this.onHover});

  final CbSearchSuggestion suggestion;
  final bool highlighted;
  final VoidCallback onPressed;
  final VoidCallback onHover;

  @override
  Widget build(BuildContext context) {
    final c = context.cb;
    return ExcludeFocus(
      child: CbPressable(
        onPressed: onPressed,
        onHoverChanged: (hovered) {
          if (hovered) onHover();
        },
        semanticLabel: [suggestion.label, ?suggestion.description].join(', '),
        selected: highlighted,
        excludeSemantics: true,
        borderRadius: BorderRadius.zero,
        centered: false,
        haptics: false,
        builder: (context, s) => Container(
          constraints: const BoxConstraints(minHeight: CbSize.touchTarget),
          padding: const EdgeInsets.symmetric(horizontal: CbSpace.s400, vertical: CbSpace.s200),
          color: highlighted ? c.backgroundTertiary : Colors.transparent,
          child: Row(children: [
            Icon(suggestion.icon ?? Icons.search_rounded, size: CbSize.iconMedium, color: c.contentSecondary),
            const SizedBox(width: CbSpace.s300),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text(suggestion.label, style: CbType.paragraphMedium.copyWith(color: c.contentPrimary)),
                if (suggestion.description != null)
                  Text(suggestion.description!, style: CbType.paragraphSmall.copyWith(color: c.contentSecondary)),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}
