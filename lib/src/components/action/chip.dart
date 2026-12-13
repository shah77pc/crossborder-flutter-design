import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/color_math.dart';
import '../../foundation/format.dart';
import '../../foundation/interaction.dart';
import '../../foundation/locale.dart';
import '../../foundation/theme.dart';
import '../../foundation/tokens.dart';

// The brass check on a selected (ink) chip reaches the 3:1 non-text floor against the ink.
const double _checkContrast = 3;

enum _CbChipKind { filter, action, input }

/// A compact, 32px pill (44px hit area) that filters, suggests or shows an applied choice.
///
/// - [CbChip.filter] toggles a filter on and off: "Studio" / "Estudio", "Saved" / "Guardados".
///   Selected chips turn ink (`accent`) with a brass check, so the state never rests on color
///   alone. Announced as a toggle button.
/// - [CbChip.action] runs one action: chat quick replies ("Is parking included?" / "¿Incluye
///   estacionamiento?"), map place chips ("Border crossing" / "Garita").
/// - [CbChip.input] shows an applied choice with a remove glyph: pressing it, Delete or Backspace
///   removes it ("Remove 2 bedrooms" / "Quitar 2 recámaras").
///
/// Chips sit on the ground and over the map alike: the resting fill is `background-primary` with
/// a `border-opaque` edge. Group several with [CbChipGroup].
class CbChip extends StatelessWidget {
  /// A filter toggle; [onSelected] null shows the disabled state.
  const CbChip.filter({
    super.key,
    required this.label,
    required this.selected,
    required this.onSelected,
    this.icon,
    this.count,
    this.semanticLabel,
    this.focusNode,
  })  : onPressed = null,
        onRemoved = null,
        _kind = _CbChipKind.filter;

  /// A one-shot action chip; [onPressed] null shows the disabled state.
  const CbChip.action({super.key, required this.label, required this.onPressed, this.icon, this.semanticLabel, this.focusNode})
      : selected = false,
        onSelected = null,
        onRemoved = null,
        count = null,
        _kind = _CbChipKind.action;

  /// An applied choice that can be removed; [onRemoved] null shows the disabled state.
  const CbChip.input({super.key, required this.label, required this.onRemoved, this.icon, this.semanticLabel, this.focusNode})
      : selected = false,
        onSelected = null,
        onPressed = null,
        count = null,
        _kind = _CbChipKind.input;

  /// One to three words, sentence case, in the active language.
  final String label;

  /// Whether a filter chip is on. Always false for action and input chips.
  final bool selected;

  /// Filter chips: called with the new state.
  final ValueChanged<bool>? onSelected;

  /// Action chips: called on tap, Enter or Space.
  final VoidCallback? onPressed;

  /// Input chips: called on tap, Enter, Space, Delete or Backspace.
  final VoidCallback? onRemoved;

  /// Optional 16px leading glyph from `Icons.*_rounded`; a selected filter shows a check instead.
  final IconData? icon;

  /// Filter chips: the number of results, shown after the label in tabular figures.
  final int? count;

  /// Overrides the spoken label.
  final String? semanticLabel;

  /// Focus node for keyboard control.
  final FocusNode? focusNode;

  final _CbChipKind _kind;

  @override
  Widget build(BuildContext context) {
    switch (_kind) {
      case _CbChipKind.filter:
        final onSelected = this.onSelected;
        return _CbChipBody(
          kind: _kind,
          label: label,
          icon: icon,
          count: count,
          selected: selected,
          toggled: selected,
          semanticLabel: semanticLabel,
          focusNode: focusNode,
          onPressed: onSelected == null ? null : () => onSelected(!selected),
        );
      case _CbChipKind.action:
        return _CbChipBody(kind: _kind, label: label, icon: icon, semanticLabel: semanticLabel, focusNode: focusNode, onPressed: onPressed);
      case _CbChipKind.input:
        final onRemoved = this.onRemoved;
        final body = _CbChipBody(
          kind: _kind,
          label: label,
          icon: icon,
          semanticLabel: semanticLabel ?? '${const CbCopy('Remove', 'Quitar').of(context)} $label',
          focusNode: focusNode,
          onPressed: onRemoved,
        );
        if (onRemoved == null) return body;
        // Key events bubble up from the chip's focus node, so Delete and Backspace work while the
        // chip is focused.
        return CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.delete): onRemoved,
            const SingleActivator(LogicalKeyboardKey.backspace): onRemoved,
          },
          child: body,
        );
    }
  }
}

/// The face of every chip, shared by [CbChip] and [CbChipGroup].
class _CbChipBody extends StatelessWidget {
  const _CbChipBody({
    required this.kind,
    required this.label,
    required this.onPressed,
    this.icon,
    this.count,
    this.selected = false,
    this.toggled,
    this.checked,
    this.exclusive = false,
    this.semanticLabel,
    this.focusNode,
  });

  final _CbChipKind kind;
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final int? count;
  final bool selected;
  final bool? toggled;
  final bool? checked;
  final bool exclusive;
  final String? semanticLabel;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final c = context.cb;
    final lang = context.cbLang;
    final input = kind == _CbChipKind.input;
    final (fill, hover, edge, text) = selected
        ? (c.accent, c.accentHover, c.accent, c.contentOnAccent)
        : input
            ? (c.backgroundTertiary, c.borderOpaque, c.backgroundTertiary, c.contentPrimary)
            : (c.backgroundPrimary, c.backgroundTertiary, c.borderOpaque, c.contentPrimary);
    final glyphColor = selected ? cbEnsureContrast(c.brass, c.accent, _checkContrast) : text;
    final lead = selected ? Icons.check_rounded : icon;
    final countText = count == null ? null : CbFormat.number(lang, count!);
    final spoken = semanticLabel ?? (countText == null ? label : '$label, $countText');
    final radius = BorderRadius.circular(CbRadius.pill);
    final duration = context.cbDuration(CbDuration.fast);
    return CbPressable(
      onPressed: onPressed,
      semanticLabel: spoken,
      toggled: toggled,
      checked: checked,
      inMutuallyExclusiveGroup: exclusive,
      excludeSemantics: true,
      focusNode: focusNode,
      borderRadius: radius,
      builder: (context, s) => AnimatedOpacity(
        opacity: onPressed == null ? CbOpacity.disabled : 1,
        duration: duration,
        child: AnimatedContainer(
          duration: duration,
          curve: CbEasing.standard,
          height: CbSize.controlXsmall,
          padding: const EdgeInsets.symmetric(horizontal: CbSpace.s300 - CbStroke.hairline),
          decoration: BoxDecoration(
            color: s.active ? hover : fill,
            borderRadius: radius,
            border: Border.all(color: s.hovered && !selected && !input ? c.contentPrimary : edge, width: CbStroke.hairline),
          ),
          // The width eases when the check appears or leaves (zero under reduced motion).
          child: AnimatedSize(
            duration: duration,
            curve: CbEasing.standard,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (lead != null) ...[
                  Icon(lead, size: CbSize.iconSmall, color: glyphColor),
                  const SizedBox(width: CbSpace.s100),
                ],
                Flexible(
                  child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: CbType.labelSmall.copyWith(color: text)),
                ),
                if (countText != null) ...[
                  const SizedBox(width: CbSpace.s100),
                  Text(countText, style: CbType.tabular(CbType.labelSmall).copyWith(color: selected ? text : c.contentSecondary)),
                ],
                if (input) ...[
                  const SizedBox(width: CbSpace.s100),
                  Icon(Icons.close_rounded, size: CbSize.iconSmall, color: c.contentSecondary),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One choice of a [CbChipGroup].
@immutable
class CbChipOption<T> {
  /// Creates an option.
  const CbChipOption({required this.value, required this.label, this.icon, this.count, this.enabled = true, this.semanticLabel});

  /// The value reported through [CbChipGroup.onChanged].
  final T value;

  /// One to three words, sentence case.
  final String label;

  /// Optional 16px leading glyph.
  final IconData? icon;

  /// Number of results, shown after the label.
  final int? count;

  /// False shows this chip disabled.
  final bool enabled;

  /// Overrides the spoken label.
  final String? semanticLabel;
}

/// A row of filter chips with one Tab stop and arrow-key movement.
///
/// Single choice ([multiple] false) behaves like a radio group: arrows move focus and select,
/// each chip is announced as "1 of 4, checked". Multiple choice behaves like a toolbar of toggle
/// buttons: arrows move focus, Space or Enter toggles. Home and End jump to the ends. [scroll]
/// keeps the chips on one line that scrolls sideways (the map's place chips); otherwise they wrap.
class CbChipGroup<T> extends StatefulWidget {
  /// Creates a chip group; [onChanged] null shows every chip disabled.
  const CbChipGroup({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.multiple = false,
    this.scroll = false,
    this.semanticLabel,
  });

  /// The chips, in order.
  final List<CbChipOption<T>> options;

  /// The values that are on. Single choice uses at most one.
  final Set<T> selected;

  /// Called with the new set of values.
  final ValueChanged<Set<T>>? onChanged;

  /// Allows several chips on at once.
  final bool multiple;

  /// One sideways-scrolling line instead of wrapping lines.
  final bool scroll;

  /// Names the group for assistive tech: "Filter homes" / "Filtrar casas".
  final String? semanticLabel;

  @override
  State<CbChipGroup<T>> createState() => _CbChipGroupState<T>();
}

class _CbChipGroupState<T> extends State<CbChipGroup<T>> with CbRovingFocus<CbChipGroup<T>> {
  void _press(int i) {
    final onChanged = widget.onChanged;
    if (onChanged == null) return;
    final value = widget.options[i].value;
    if (!widget.multiple) {
      if (!widget.selected.contains(value) || widget.selected.length != 1) onChanged({value});
      return;
    }
    final next = {...widget.selected};
    if (!next.remove(value)) next.add(value);
    onChanged(next);
  }

  bool _usable(int i) => widget.onChanged != null && widget.options[i].enabled;

  /// Moves focus [delta] chips from the focused one, wrapping around, or to the first ([edge] -1)
  /// or last ([edge] 1) chip; disabled chips are skipped in the direction of travel.
  void _move({int delta = 0, int edge = 0}) {
    final current = focusNodes.indexWhere((n) => n.hasFocus);
    if (current < 0) return;
    final n = widget.options.length;
    final step = edge != 0 ? -edge : (delta > 0 ? 1 : -1);
    var i = switch (edge) { 1 => n - 1, -1 => 0, _ => ((current + delta) % n + n) % n };
    for (var tries = 0; tries < n && !_usable(i); tries++) {
      i = ((i + step) % n + n) % n;
    }
    if (!_usable(i) || i == current) return;
    final node = focusNodes[i];
    node.requestFocus();
    final ctx = node.context;
    if (ctx != null) Scrollable.ensureVisible(ctx, duration: context.cbDuration(CbDuration.fast), curve: CbEasing.standard);
    if (!widget.multiple) _press(i);
  }

  @override
  Widget build(BuildContext context) {
    final options = widget.options;
    syncFocusNodes(options.length);
    var stop = options.indexWhere((o) => widget.selected.contains(o.value));
    if (stop < 0 || !_usable(stop)) stop = List.generate(options.length, (i) => i).firstWhere(_usable, orElse: () => -1);
    syncTabStop(stop);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final chips = [
      for (var i = 0; i < options.length; i++)
        _CbChipBody(
          kind: _CbChipKind.filter,
          label: options[i].label,
          icon: options[i].icon,
          count: options[i].count,
          selected: widget.selected.contains(options[i].value),
          toggled: widget.multiple ? widget.selected.contains(options[i].value) : null,
          checked: widget.multiple ? null : widget.selected.contains(options[i].value),
          exclusive: !widget.multiple,
          semanticLabel: options[i].semanticLabel,
          focusNode: focusNodes[i],
          onPressed: _usable(i) ? () => _press(i) : null,
        ),
    ];
    Widget body = widget.scroll
        ? SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [for (var i = 0; i < chips.length; i++) ...[if (i > 0) const SizedBox(width: CbSpace.s200), chips[i]]]),
          )
        : Wrap(spacing: CbSpace.s200, crossAxisAlignment: WrapCrossAlignment.center, children: chips);
    body = CallbackShortcuts(
      bindings: {
        SingleActivator(rtl ? LogicalKeyboardKey.arrowLeft : LogicalKeyboardKey.arrowRight): () => _move(delta: 1),
        SingleActivator(rtl ? LogicalKeyboardKey.arrowRight : LogicalKeyboardKey.arrowLeft): () => _move(delta: -1),
        const SingleActivator(LogicalKeyboardKey.arrowDown): () => _move(delta: 1),
        const SingleActivator(LogicalKeyboardKey.arrowUp): () => _move(delta: -1),
        const SingleActivator(LogicalKeyboardKey.home): () => _move(edge: -1),
        const SingleActivator(LogicalKeyboardKey.end): () => _move(edge: 1),
      },
      child: body,
    );
    return Semantics(container: true, explicitChildNodes: true, label: widget.semanticLabel, child: body);
  }
}
