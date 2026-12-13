import 'package:flutter/material.dart';

import '../../foundation/locale.dart';
import '../../foundation/theme.dart';
import '../../foundation/tokens.dart';
import '../input/field.dart';
import '../input/segmented_control.dart';
import 'button.dart';
import 'icon_button.dart';

// The save heart pops to this scale and back when a home is saved (off under reduced motion).
const double _popScale = 1.18;

/// How a [CbSaveToggle] or [CbCompareToggle] is drawn.
enum CbToggleStyle {
  /// An outlined icon button on the page ground: list rows, the listing header.
  icon,

  /// A frosted, raised icon button over a photograph: listing cards, the gallery.
  onPhoto,

  /// A secondary button with a glyph and a visible label: "Save" / "Guardar", "Compare" /
  /// "Comparar".
  labeled,
}

/// Pops [child] (scale `1 → 1.18 → 1`, `moderate`, `emphasized`) each time [trigger] turns true.
/// Still under reduced motion.
class _CbPop extends StatefulWidget {
  const _CbPop({required this.trigger, required this.child});

  final bool trigger;
  final Widget child;

  @override
  State<_CbPop> createState() => _CbPopState();
}

class _CbPopState extends State<_CbPop> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this);
  late final Animation<double> _scale = TweenSequence<double>([
    TweenSequenceItem(tween: Tween<double>(begin: 1, end: _popScale).chain(CurveTween(curve: CbEasing.emphasized)), weight: 1),
    TweenSequenceItem(tween: Tween<double>(begin: _popScale, end: 1).chain(CurveTween(curve: CbEasing.standard)), weight: 1),
  ]).animate(_controller);

  @override
  void didUpdateWidget(_CbPop oldWidget) {
    super.didUpdateWidget(oldWidget);
    final duration = context.cbDuration(CbDuration.moderate);
    if (widget.trigger && !oldWidget.trigger && duration > Duration.zero) {
      _controller
        ..duration = duration
        ..forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScaleTransition(scale: _scale, child: widget.child);
}

/// The save (favorite) heart for a home. Announced as the toggle button "Save Sample apartment" /
/// "Guardar Departamento de ejemplo", pressed or not; saved shows the brass signature with a filled
/// heart, which pops (`moderate`) the moment it is saved.
///
/// The toast that confirms the change ("Saved" / "Guardado") is the app's job.
class CbSaveToggle extends StatelessWidget {
  /// Creates a save toggle; [onChanged] null shows the disabled state.
  const CbSaveToggle({
    super.key,
    required this.saved,
    required this.onChanged,
    required this.subject,
    this.style = CbToggleStyle.icon,
    this.size = CbButtonSize.medium,
  });

  /// Whether the home is saved.
  final bool saved;

  /// Called with the new state.
  final ValueChanged<bool>? onChanged;

  /// The home's name, spoken after "Save" / "Guardar".
  final String subject;

  /// Icon, on-photo or labeled.
  final CbToggleStyle style;

  /// Button size.
  final CbButtonSize size;

  @override
  Widget build(BuildContext context) {
    final onChanged = this.onChanged;
    final press = onChanged == null ? null : () => onChanged(!saved);
    final spoken = '${const CbCopy('Save', 'Guardar').of(context)} $subject';
    final Widget button = switch (style) {
      CbToggleStyle.labeled => CbButton(
          label: saved ? const CbCopy('Saved', 'Guardado').of(context) : const CbCopy('Save', 'Guardar').of(context),
          onPressed: press,
          kind: CbButtonKind.secondary,
          size: size,
          leadingIcon: Icons.favorite_border_rounded,
          toggledIcon: Icons.favorite_rounded,
          toggled: saved,
          semanticLabel: spoken,
        ),
      CbToggleStyle.icon || CbToggleStyle.onPhoto => CbIconButton(
          icon: Icons.favorite_border_rounded,
          selectedIcon: Icons.favorite_rounded,
          selected: saved,
          semanticLabel: spoken,
          onPressed: press,
          size: size,
          kind: style == CbToggleStyle.onPhoto ? CbIconButtonKind.onPhoto : CbIconButtonKind.secondary,
          raised: style == CbToggleStyle.onPhoto,
        ),
    };
    return _CbPop(trigger: saved, child: button);
  }
}

/// Adds a home to the comparison set or takes it out. Announced as the toggle button "Compare
/// Sample apartment" / "Comparar Departamento de ejemplo"; on shows the brass signature with a check.
///
/// While [limitReached] (and this home is not compared) the toggle keeps its look and focus but
/// a press calls [onLimitPressed] instead of [onChanged], so the app can say why; the hint
/// "Compare up to 3 homes" / "Compara hasta 3 casas" is spoken with it.
class CbCompareToggle extends StatelessWidget {
  /// Creates a compare toggle; [onChanged] null shows the disabled state.
  const CbCompareToggle({
    super.key,
    required this.compared,
    required this.onChanged,
    required this.subject,
    this.limitReached = false,
    this.onLimitPressed,
    this.limit = 3,
    this.style = CbToggleStyle.labeled,
    this.size = CbButtonSize.small,
  });

  /// Whether the home is in the comparison set.
  final bool compared;

  /// Called with the new state.
  final ValueChanged<bool>? onChanged;

  /// The home's name, spoken after "Compare" / "Comparar".
  final String subject;

  /// The comparison set is full.
  final bool limitReached;

  /// Called instead of [onChanged] when pressed while [limitReached] and not [compared].
  final VoidCallback? onLimitPressed;

  /// How many homes can be compared, for the spoken hint.
  final int limit;

  /// Labeled (default), icon or on-photo.
  final CbToggleStyle style;

  /// Button size.
  final CbButtonSize size;

  @override
  Widget build(BuildContext context) {
    final onChanged = this.onChanged;
    final blocked = limitReached && !compared;
    final VoidCallback? press = onChanged == null ? null : (blocked ? (onLimitPressed ?? () {}) : () => onChanged(!compared));
    final spoken = '${const CbCopy('Compare', 'Comparar').of(context)} $subject';
    final hint = blocked ? CbCopy('Compare up to $limit homes', 'Compara hasta $limit casas').of(context) : null;
    return switch (style) {
      CbToggleStyle.labeled => CbButton(
          label: const CbCopy('Compare', 'Comparar').of(context),
          onPressed: press,
          kind: CbButtonKind.secondary,
          size: size,
          leadingIcon: Icons.compare_arrows_rounded,
          toggledIcon: Icons.check_rounded,
          toggled: compared,
          semanticLabel: spoken,
          hint: hint,
        ),
      CbToggleStyle.icon || CbToggleStyle.onPhoto => CbIconButton(
          icon: Icons.compare_arrows_rounded,
          selectedIcon: Icons.check_rounded,
          selected: compared,
          semanticLabel: spoken,
          hint: hint,
          onPressed: press,
          size: size,
          kind: style == CbToggleStyle.onPhoto ? CbIconButtonKind.onPhoto : CbIconButtonKind.secondary,
          raised: style == CbToggleStyle.onPhoto,
        ),
    };
  }
}

/// Switches the interface between English and Spanish.
///
/// The default is a small two-segment [CbSegmentedControl], "EN | ES", announced as the group
/// "Language" / "Idioma" whose segments are "English" and "Español" (each in its own language),
/// "1 of 2, checked". One Tab stop; Left and Right move and select. [compact] is a single small
/// button showing the other language's code ("ES"), announced in that language: "Cambiar idioma
/// a español" / "Switch language to English".
class CbLanguageToggle extends StatelessWidget {
  /// Creates a language toggle; [onChanged] null shows the disabled state.
  const CbLanguageToggle({super.key, required this.value, required this.onChanged, this.compact = false});

  /// The active language.
  final CbLang value;

  /// Called with the chosen language.
  final ValueChanged<CbLang>? onChanged;

  /// One button that switches to the other language.
  final bool compact;

  static String _code(CbLang lang) => lang == CbLang.en ? 'EN' : 'ES';

  // Each language names itself, so a listener finds their own.
  static String _name(CbLang lang) => lang == CbLang.en ? 'English' : 'Español';

  @override
  Widget build(BuildContext context) {
    final onChanged = this.onChanged;
    if (compact) {
      final other = value == CbLang.en ? CbLang.es : CbLang.en;
      return CbButton(
        label: _code(other),
        onPressed: onChanged == null ? null : () => onChanged(other),
        kind: CbButtonKind.secondary,
        size: CbButtonSize.small,
        semanticLabel: other == CbLang.es ? 'Cambiar idioma a español' : 'Switch language to English',
      );
    }
    // The system's one segmented look: cedar's control, at the small header size.
    return CbSegmentedControl<CbLang>(
      value: value,
      onChanged: onChanged,
      size: CbFieldSize.small,
      semanticLabel: const CbCopy('Language', 'Idioma').of(context),
      segments: [for (final lang in CbLang.values) CbSegment(lang, label: _code(lang), semanticLabel: _name(lang))],
    );
  }
}
