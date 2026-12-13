import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/interaction.dart';
import '../../foundation/locale.dart';
import '../../foundation/theme.dart';
import '../../foundation/tokens.dart';
import '../surfaces/popover.dart';
import 'field.dart';

/// One option of a [CbSelect].
@immutable
class CbSelectOption<T> {
  /// Creates an option.
  const CbSelectOption(this.value, this.label, {this.shortLabel, this.description, this.icon, this.enabled = true});

  /// The value reported when chosen.
  final T value;

  /// Visible label, also shown in the closed field: "Featured" / "Destacados".
  final String label;

  /// Shorter text for the closed field when it is narrow: "+52" for "Mexico (+52)". The spoken
  /// name keeps [label].
  final String? shortLabel;

  /// Second line in the menu only: "Mexico (+52)".
  final String? description;

  /// Leading 20px icon, shown in the menu and in the closed field.
  final IconData? icon;

  /// False shows the option dimmed and skips it with the arrow keys.
  final bool enabled;
}

/// Picks one value from a list too long for a radio group or segmented control: sort order,
/// country, nights, an admin status. It looks like a text field and opens a menu under itself.
///
/// The field is one button ("Sort, Featured", collapsed or expanded). Enter, Space, Arrow Down or
/// Arrow Up opens the menu with the current value highlighted; the arrows, Home and End move the
/// highlight past disabled options; typing a letter jumps to the next option that starts with it;
/// Enter or Space chooses; Escape, Tab or a tap outside closes. Focus stays on the field the whole
/// time. The menu fades in over `CbDuration.fast` and the chevron turns with it.
class CbSelect<T> extends StatefulWidget {
  /// Creates a select. [onChanged] null shows the disabled state.
  const CbSelect({
    super.key,
    this.label,
    required this.options,
    required this.value,
    required this.onChanged,
    this.placeholder,
    this.helper,
    this.error,
    this.optional = false,
    this.size = CbFieldSize.medium,
    this.semanticLabel,
    this.focusNode,
    this.menuWidth,
  });

  /// Label above the field: "Sort" / "Ordenar".
  final String? label;

  /// The options, in menu order.
  final List<CbSelectOption<T>> options;

  /// The chosen value, or null to show [placeholder].
  final T? value;

  /// Called with the chosen value. Null shows the disabled state.
  final ValueChanged<T>? onChanged;

  /// Shown while nothing is chosen. Defaults to "Choose" / "Elige".
  final String? placeholder;

  /// Helper line under the field.
  final String? helper;

  /// Error message; shows the error state.
  final String? error;

  /// Appends the optional marker to [label].
  final bool optional;

  /// Field height and text size.
  final CbFieldSize size;

  /// Spoken name when there is no visible [label].
  final String? semanticLabel;

  /// Focus node of the field; one is created when omitted.
  final FocusNode? focusNode;

  /// Width of the menu; null makes it exactly as wide as the field. Set it when the field is
  /// narrower than the options (a dial-code picker).
  final double? menuWidth;

  @override
  State<CbSelect<T>> createState() => _CbSelectState<T>();
}

class _CbSelectState<T> extends State<CbSelect<T>> {
  final _menu = CbPopoverController();
  final _scroll = ScrollController();
  List<GlobalKey> _rowKeys = const [];
  int _highlight = -1;

  bool get _enabled => widget.onChanged != null;
  int get _selectedIndex => widget.options.indexWhere((o) => o.value == widget.value);

  @override
  void initState() {
    super.initState();
    _menu.addListener(_menuChanged);
  }

  @override
  void didUpdateWidget(CbSelect<T> old) {
    super.didUpdateWidget(old);
    if (!_enabled && _menu.isOpen) _menu.close();
    CbFieldMessage.announceChange(context, old.error, widget.error);
  }

  @override
  void dispose() {
    _menu.removeListener(_menuChanged);
    _menu.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _menuChanged() => setState(() {});

  void _open() {
    if (!_enabled) return;
    final selected = _selectedIndex;
    _highlight = selected >= 0 && widget.options[selected].enabled ? selected : _next(-1, 1);
    _menu.open();
    _reveal();
  }

  void _choose(int i) {
    if (i < 0 || !widget.options[i].enabled || !_enabled) return;
    _menu.close();
    if (widget.options[i].value != widget.value) widget.onChanged!(widget.options[i].value);
  }

  /// The next enabled option after [from] in [direction], or [from] when there is none.
  int _next(int from, int direction) {
    final n = widget.options.length;
    for (var i = from + direction; i >= 0 && i < n; i += direction) {
      if (widget.options[i].enabled) return i;
    }
    return from;
  }

  void _moveTo(int i) {
    if (i == _highlight || i < 0) return;
    setState(() => _highlight = i);
    _reveal();
  }

  // Keeps the highlighted row in view once the menu has laid out: the first call scrolls it up
  // into view when it sits below the fold, the second down when it sits above.
  void _reveal() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final i = _highlight;
      if (!mounted || i < 0 || i >= _rowKeys.length) return;
      final row = _rowKeys[i].currentContext;
      if (row != null) Scrollable.ensureVisible(row, alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd);
      if (row != null) Scrollable.ensureVisible(row, alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtStart);
    });
  }

  // Type-ahead: the next enabled option whose label starts with [char], after the highlight while
  // the menu is open, else after the chosen value.
  void _jumpTo(String char) {
    final n = widget.options.length;
    final lower = char.toLowerCase();
    final from = _menu.isOpen ? _highlight : _selectedIndex;
    for (var step = 1; step <= n; step++) {
      final i = (from + step) % n;
      final o = widget.options[i];
      if (o.enabled && o.label.toLowerCase().startsWith(lower)) {
        if (_menu.isOpen) {
          _moveTo(i);
        } else if (o.value != widget.value) {
          widget.onChanged!(o.value);
        }
        return;
      }
    }
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (!_enabled || (event is! KeyDownEvent && event is! KeyRepeatEvent)) return KeyEventResult.ignored;
    final key = event.logicalKey;
    final open = _menu.isOpen;
    if (key == LogicalKeyboardKey.arrowDown || key == LogicalKeyboardKey.arrowUp) {
      if (!open) {
        _open();
      } else {
        _moveTo(_next(_highlight, key == LogicalKeyboardKey.arrowDown ? 1 : -1));
      }
      return KeyEventResult.handled;
    }
    if (open && key == LogicalKeyboardKey.home) {
      _moveTo(_next(-1, 1));
      return KeyEventResult.handled;
    }
    if (open && key == LogicalKeyboardKey.end) {
      _moveTo(_next(widget.options.length, -1));
      return KeyEventResult.handled;
    }
    if (open && key == LogicalKeyboardKey.tab) {
      _menu.close();
      return KeyEventResult.ignored;
    }
    final char = event.character;
    if (char != null && char.trim().length == 1 && !HardwareKeyboard.instance.isControlPressed && !HardwareKeyboard.instance.isMetaPressed) {
      _jumpTo(char);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.cb;
    final lang = context.cbLang;
    if (_rowKeys.length != widget.options.length) {
      _rowKeys = List.generate(widget.options.length, (_) => GlobalKey());
    }
    final selected = _selectedIndex;
    final current = selected >= 0 ? widget.options[selected] : null;
    final open = _menu.isOpen;
    final status = widget.error != null ? CbFieldStatus.error : CbFieldStatus.none;
    final textStyle = widget.size.textStyle;
    final placeholder = widget.placeholder ?? const CbCopy('Choose', 'Elige').resolve(lang);
    final name = [
      ?(widget.semanticLabel ?? widget.label),
      if (widget.optional) CbFieldLabel.optionalMarker(context),
    ].join(' ');

    final trigger = Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: _onKey,
      child: CbPressable(
        onPressed: _enabled ? () => open ? (_highlight >= 0 ? _choose(_highlight) : _menu.close()) : _open() : null,
        semanticLabel: [if (name.isNotEmpty) name, current?.label ?? placeholder].join(', '),
        hint: widget.error ?? widget.helper,
        expanded: open,
        excludeSemantics: true,
        focusNode: widget.focusNode,
        borderRadius: BorderRadius.circular(CbRadius.r200),
        centered: false,
        mouseCursor: _enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
        builder: (context, s) => CbFieldBox(
          focused: open,
          status: status,
          enabled: _enabled,
          size: widget.size,
          child: Row(children: [
            if (current?.icon != null) ...[
              Icon(current!.icon, size: CbSize.iconMedium, color: _enabled ? c.contentPrimary : c.contentDisabled),
              const SizedBox(width: CbSpace.s200),
            ],
            Expanded(
              child: Text(
                current?.shortLabel ?? current?.label ?? placeholder,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textStyle.copyWith(
                  color: !_enabled
                      ? c.contentDisabled
                      : current == null
                          ? c.contentPlaceholder
                          : c.contentPrimary,
                ),
              ),
            ),
            const SizedBox(width: CbSpace.s200),
            AnimatedRotation(
              turns: open ? 0.5 : 0,
              duration: context.cbDuration(CbDuration.fast),
              curve: CbEasing.standard,
              child: Icon(Icons.expand_more_rounded, size: CbSize.iconLarge, color: _enabled ? c.contentPrimary : c.contentDisabled),
            ),
          ]),
        ),
      ),
    );

    final popover = CbPopover(
      controller: _menu,
      matchAnchorWidth: widget.menuWidth == null,
      maxWidth: widget.menuWidth ?? 320,
      takeFocus: false,
      padding: const EdgeInsets.symmetric(vertical: CbSpace.s200),
      semanticLabel: name.isEmpty ? null : name,
      contentBuilder: (context) => SingleChildScrollView(
        controller: _scroll,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          for (var i = 0; i < widget.options.length; i++)
            _OptionRow(
              key: _rowKeys[i],
              option: widget.options[i],
              selected: i == selected,
              highlighted: i == _highlight,
              onPressed: widget.options[i].enabled ? () => _choose(i) : null,
              onHover: () => _moveTo(i),
            ),
        ]),
      ),
      child: trigger,
    );

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      if (widget.label != null) CbFieldLabel(widget.label!, optional: widget.optional, enabled: _enabled),
      popover,
      if (widget.error != null || widget.helper != null)
        CbFieldMessage(status: status, message: widget.error ?? widget.helper, enabled: _enabled),
    ]);
  }
}

/// A 44px menu row: optional icon, label and description, a check on the chosen one, and the
/// `backgroundTertiary` highlight under the pointer or the keyboard. Out of the Tab order: the
/// field keeps focus and drives the highlight.
class _OptionRow<T> extends StatelessWidget {
  const _OptionRow({
    super.key,
    required this.option,
    required this.selected,
    required this.highlighted,
    required this.onPressed,
    required this.onHover,
  });

  final CbSelectOption<T> option;
  final bool selected;
  final bool highlighted;
  final VoidCallback? onPressed;
  final VoidCallback onHover;

  @override
  Widget build(BuildContext context) {
    final c = context.cb;
    final enabled = onPressed != null;
    return ExcludeFocus(
      child: CbPressable(
        onPressed: onPressed,
        onHoverChanged: (hovered) {
          if (hovered && enabled) onHover();
        },
        semanticLabel: [option.label, ?option.description].join(', '),
        selected: selected,
        excludeSemantics: true,
        borderRadius: BorderRadius.zero,
        centered: false,
        haptics: false,
        builder: (context, s) => AnimatedContainer(
          duration: context.cbDuration(CbDuration.instant),
          constraints: const BoxConstraints(minHeight: CbSize.touchTarget),
          padding: const EdgeInsets.symmetric(horizontal: CbSpace.s400, vertical: CbSpace.s200),
          color: highlighted && enabled ? c.backgroundTertiary : Colors.transparent,
          child: Row(children: [
            if (option.icon != null) ...[
              Icon(option.icon, size: CbSize.iconMedium, color: enabled ? c.contentPrimary : c.contentDisabled),
              const SizedBox(width: CbSpace.s300),
            ],
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text(
                  option.label,
                  style: CbType.paragraphMedium.copyWith(
                    color: enabled ? c.contentPrimary : c.contentDisabled,
                    fontWeight: selected ? FontWeight.w600 : null,
                  ),
                ),
                if (option.description != null)
                  Text(option.description!, style: CbType.paragraphSmall.copyWith(color: enabled ? c.contentSecondary : c.contentDisabled)),
              ]),
            ),
            if (selected) ...[
              const SizedBox(width: CbSpace.s300),
              Icon(Icons.check_rounded, size: CbSize.iconMedium, color: c.contentPrimary),
            ],
          ]),
        ),
      ),
    );
  }
}
