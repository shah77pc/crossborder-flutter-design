import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/interaction.dart';
import '../../foundation/theme.dart';
import '../../foundation/tokens.dart';
import 'field.dart';

/// A whole-number counter with minus and plus buttons: guests, nights, beds.
///
/// One Tab stop. Arrow Up or Right adds [step], Down or Left takes it away, Home and End jump to
/// [min] and [max]. A screen reader hears one adjustable control ("Adults, 2 guests") and swipes up
/// or down to change it; at a limit it hears [maxReachedHint] or [minReachedHint]. The buttons are
/// pointer targets only, so assistive tech never meets three separate stops.
class CbStepper extends StatefulWidget {
  /// Creates a stepper. [onChanged] null shows the disabled state.
  const CbStepper({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 99,
    this.step = 1,
    this.label,
    this.description,
    this.valueLabel,
    this.minReachedHint,
    this.maxReachedHint,
    this.size = CbFieldSize.medium,
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
  }) : assert(min <= max, 'min must not exceed max'),
       assert(step > 0, 'step must be positive');

  /// The current count, clamped to [min]..[max] for display.
  final int value;

  /// Called with the new count. Null shows the disabled state.
  final ValueChanged<int>? onChanged;

  /// Lowest count; the minus button disables there.
  final int min;

  /// Highest count; the plus button disables there. Keep it real (the home's guest limit).
  final int max;

  /// Amount added or taken away per press.
  final int step;

  /// Name shown at the start of the row: "Adults" / "Adultos". Without it only the buttons and
  /// the value show; then pass [semanticLabel].
  final String? label;

  /// Second line under [label]: "Ages 13+" / "13 años o más".
  final String? description;

  /// Formats the value for display and speech: `(n) => CbFormat.guests(lang, n)` gives
  /// "2 guests" / "2 huéspedes". Defaults to the plain number.
  final String Function(int value)? valueLabel;

  /// Spoken when the count reaches [min] and used as the minus button's hint there:
  /// "At least 1 adult" / "Mínimo 1 adulto".
  final String? minReachedHint;

  /// Spoken when the count reaches [max] and used as the plus button's hint there:
  /// "Max 4 guests" / "Máximo 4 huéspedes".
  final String? maxReachedHint;

  /// Button size: small 32px, medium 36px, large 44px circles, each inside a 44px target.
  final CbFieldSize size;

  /// Spoken name when there is no visible [label].
  final String? semanticLabel;

  /// Focus node for the control; one is created when omitted.
  final FocusNode? focusNode;

  /// Focuses the control when it is first built.
  final bool autofocus;

  @override
  State<CbStepper> createState() => _CbStepperState();
}

class _CbStepperState extends State<CbStepper> {
  bool _highlight = false;

  int get _value => widget.value.clamp(widget.min, widget.max);
  bool get _enabled => widget.onChanged != null;
  bool get _canDecrease => _enabled && _value > widget.min;
  bool get _canIncrease => _enabled && _value < widget.max;

  String _format(int v) => widget.valueLabel?.call(v) ?? '$v';

  void _set(int next) {
    final clamped = next.clamp(widget.min, widget.max);
    if (!_enabled || clamped == _value) return;
    widget.onChanged!(clamped);
    final hint = clamped == widget.max
        ? widget.maxReachedHint
        : clamped == widget.min
            ? widget.minReachedHint
            : null;
    cbAnnounce(context, [_format(clamped), ?hint].join('. '));
  }

  void _decrease() => _set(_value - widget.step);
  void _increase() => _set(_value + widget.step);

  double get _diameter => switch (widget.size) {
        CbFieldSize.small => CbSize.controlXsmall,
        CbFieldSize.medium => CbSize.controlSmall,
        CbFieldSize.large => CbSize.touchTarget,
      };

  @override
  Widget build(BuildContext context) {
    final c = context.cb;
    final valueStyle = CbType.tabular(widget.size == CbFieldSize.small ? CbType.labelMedium : CbType.labelLarge)
        .copyWith(color: _enabled ? c.contentPrimary : c.contentDisabled);
    final name = widget.semanticLabel ?? widget.label;
    final atMax = _value >= widget.max;
    final atMin = _value <= widget.min;

    final controls = CbFocusRing(
      visible: _highlight,
      borderRadius: BorderRadius.circular(CbRadius.pill),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        _StepButton(
          icon: Icons.remove_rounded,
          diameter: _diameter,
          onPressed: _canDecrease ? _decrease : null,
        ),
        ConstrainedBox(
          // Room for two digits, so the buttons do not jump between 9 and 10.
          constraints: const BoxConstraints(minWidth: CbSpace.s800),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: CbSpace.s200),
            child: Text(_format(_value), textAlign: TextAlign.center, style: valueStyle),
          ),
        ),
        _StepButton(
          icon: Icons.add_rounded,
          diameter: _diameter,
          onPressed: _canIncrease ? _increase : null,
        ),
      ]),
    );

    final row = Row(children: [
      if (widget.label != null) ...[
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text(widget.label!, style: CbType.labelMedium.copyWith(color: _enabled ? c.contentPrimary : c.contentDisabled)),
            if (widget.description != null)
              Text(widget.description!, style: CbType.paragraphSmall.copyWith(color: _enabled ? c.contentSecondary : c.contentDisabled)),
          ]),
        ),
        const SizedBox(width: CbSpace.s300),
      ],
      controls,
    ]);

    return FocusableActionDetector(
      focusNode: widget.focusNode,
      autofocus: widget.autofocus,
      enabled: _enabled,
      onShowFocusHighlight: (v) => setState(() => _highlight = v),
      shortcuts: const {
        SingleActivator(LogicalKeyboardKey.arrowUp): _StepIntent(1),
        SingleActivator(LogicalKeyboardKey.arrowRight): _StepIntent(1),
        SingleActivator(LogicalKeyboardKey.arrowDown): _StepIntent(-1),
        SingleActivator(LogicalKeyboardKey.arrowLeft): _StepIntent(-1),
        SingleActivator(LogicalKeyboardKey.home): _JumpIntent(toMax: false),
        SingleActivator(LogicalKeyboardKey.end): _JumpIntent(toMax: true),
      },
      actions: {
        _StepIntent: CallbackAction<_StepIntent>(onInvoke: (i) => i.direction > 0 ? _increase() : _decrease()),
        _JumpIntent: CallbackAction<_JumpIntent>(onInvoke: (i) => _set(i.toMax ? widget.max : widget.min)),
      },
      child: Semantics(
        container: true,
        enabled: _enabled,
        label: [?name, ?widget.description].join(', '),
        value: _format(_value),
        increasedValue: _canIncrease ? _format((_value + widget.step).clamp(widget.min, widget.max)) : null,
        decreasedValue: _canDecrease ? _format((_value - widget.step).clamp(widget.min, widget.max)) : null,
        hint: atMax ? widget.maxReachedHint : atMin ? widget.minReachedHint : null,
        onIncrease: _canIncrease ? _increase : null,
        onDecrease: _canDecrease ? _decrease : null,
        child: ExcludeSemantics(child: row),
      ),
    );
  }
}

class _StepIntent extends Intent {
  const _StepIntent(this.direction);

  final int direction;
}

class _JumpIntent extends Intent {
  const _JumpIntent({required this.toMax});

  final bool toMax;
}

/// A round minus or plus button: 1px `borderInput` edge, `fieldFillHover` on hover, darker edge
/// while pressed, `contentDisabled` at a limit. Out of the focus order (the stepper is one stop).
class _StepButton extends StatelessWidget {
  const _StepButton({required this.icon, required this.diameter, required this.onPressed});

  final IconData icon;
  final double diameter;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.cb;
    return ExcludeFocus(
      child: CbPressable(
        onPressed: onPressed,
        excludeSemantics: true,
        borderRadius: BorderRadius.circular(CbRadius.pill),
        builder: (context, s) => SizedBox.square(
          dimension: CbSize.touchTarget,
          child: Center(
            child: AnimatedContainer(
              duration: context.cbDuration(CbDuration.fast),
              curve: CbEasing.standard,
              width: diameter,
              height: diameter,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: !s.enabled
                    ? Colors.transparent
                    : s.pressed
                        ? c.backgroundTertiary
                        : s.hovered
                            ? c.fieldFillHover
                            : Colors.transparent,
                border: Border.all(
                  color: !s.enabled
                      ? c.borderSubtle
                      : s.hovered || s.pressed
                          ? c.borderInputHover
                          : c.borderInput,
                  width: CbStroke.hairline,
                ),
              ),
              child: Icon(icon, size: CbSize.iconMedium, color: s.enabled ? c.contentPrimary : c.contentDisabled),
            ),
          ),
        ),
      ),
    );
  }
}
