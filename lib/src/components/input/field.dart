import 'package:flutter/material.dart';

import '../../foundation/interaction.dart';
import '../../foundation/locale.dart';
import '../../foundation/theme.dart';
import '../../foundation/tokens.dart';

/// Validation state of an input. Error wins over success; [none] shows the helper line.
enum CbFieldStatus {
  /// No validation result: rest, hover and focus edges only.
  none,

  /// The value is invalid: 2px `negative` edge and an icon-led message announced politely.
  error,

  /// The value was accepted: 2px `positive` edge and a check.
  success,
}

/// Height of an input box. Every size keeps at least the 44px touch target, and medium and large
/// line up with `CbButtonSize.medium` and `CbButtonSize.large` so a field and a button share a row.
enum CbFieldSize {
  /// 44px: dense filters, admin toolbars.
  small,

  /// 48px: the default for forms.
  medium,

  /// 56px: the landing search and phone sign-in, where the field is the page's main control.
  large,
}

/// Layout facts that depend on [CbFieldSize], shared by every field in the input section.
extension CbFieldSizeMetrics on CbFieldSize {
  /// Minimum height of the box.
  double get height => switch (this) {
        CbFieldSize.small => CbSize.touchTarget,
        CbFieldSize.medium => CbSize.controlMedium,
        CbFieldSize.large => CbSize.controlLarge,
      };

  /// Text style of the value and the placeholder.
  TextStyle get textStyle => switch (this) {
        CbFieldSize.small => CbType.paragraphSmall,
        CbFieldSize.medium => CbType.paragraphMedium,
        CbFieldSize.large => CbType.paragraphLarge,
      };

  /// Space between the edge and the content, on both sides.
  double get inset => this == CbFieldSize.small ? CbSpace.s300 : CbSpace.s400;
}

/// The decorated box of a text input: `fieldFill` ground, a 1px `borderInput` edge at rest,
/// `borderInputHover` and `fieldFillHover` on hover, and a 2px `borderSelected`, `negative` or
/// `positive` edge while focused or validated. The padding shrinks as the edge thickens, so the
/// content never moves. Text field, search, select, phone and PIN boxes all use it, and so can
/// other sections' field-like triggers (the booking date-range field, the chat composer).
///
/// It tracks hover itself. It adds no semantics; the control inside provides them.
class CbFieldBox extends StatefulWidget {
  /// Creates a field box around [child], usually a [Row] of prefix, input and trailing actions.
  const CbFieldBox({
    super.key,
    required this.child,
    this.focused = false,
    this.status = CbFieldStatus.none,
    this.enabled = true,
    this.readOnly = false,
    this.size = CbFieldSize.medium,
    this.multiline = false,
    this.flushEnd = false,
  });

  /// The content of the box.
  final Widget child;

  /// True while the control inside has focus: draws the 2px `borderSelected` edge.
  final bool focused;

  /// Validation state; error and success edges win over focus.
  final CbFieldStatus status;

  /// False shows the disabled fill and ignores hover.
  final bool enabled;

  /// True shows a read-only box: no fill, `borderOpaque` edge, no hover.
  final bool readOnly;

  /// Minimum height and side insets.
  final CbFieldSize size;

  /// True for content that may wrap: aligns it to the top with a `space-300` inset above and
  /// below. The box still starts at the [size] height and grows with its content, so a field with
  /// one minimum line (the chat composer) starts as tall as a single-line field.
  final bool multiline;

  /// True drops the end inset, for a trailing 44px inline button that carries its own inset.
  final bool flushEnd;

  @override
  State<CbFieldBox> createState() => _CbFieldBoxState();
}

class _CbFieldBoxState extends State<CbFieldBox> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final c = context.cb;
    final hovered = _hovered && widget.enabled && !widget.readOnly;
    final (Color edge, double width) = switch (widget.status) {
      _ when !widget.enabled => (c.borderSubtle, CbStroke.hairline),
      CbFieldStatus.error => (c.negative, CbStroke.thick),
      CbFieldStatus.success => (c.positive, CbStroke.thick),
      CbFieldStatus.none when widget.focused => (c.borderSelected, CbStroke.thick),
      CbFieldStatus.none when widget.readOnly => (c.borderOpaque, CbStroke.hairline),
      CbFieldStatus.none => (hovered ? c.borderInputHover : c.borderInput, CbStroke.hairline),
    };
    final fill = !widget.enabled
        ? c.fieldFillDisabled
        : widget.readOnly
            ? Colors.transparent
            : hovered
                ? c.fieldFillHover
                : c.fieldFill;
    final inset = widget.size.inset;
    final vertical = widget.multiline ? CbSpace.s300 : 0.0;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      // The height is not animated: a size change must never overflow its slot mid-transition.
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: widget.size.height),
        child: AnimatedContainer(
        duration: context.cbDuration(CbDuration.fast),
        curve: CbEasing.standard,
        // The edge eats into the inset, so the content stays put as the edge thickens.
        padding: EdgeInsetsDirectional.fromSTEB(
          inset - width,
          vertical == 0 ? 0 : vertical - width,
          widget.flushEnd ? 0 : inset - width,
          vertical == 0 ? 0 : vertical - width,
        ),
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(CbRadius.r200),
          border: Border.all(color: edge, width: width),
        ),
        alignment: widget.multiline ? AlignmentDirectional.topStart : AlignmentDirectional.centerStart,
        child: widget.child,
        ),
      ),
    );
  }
}

/// The label above an input or a group of choices, with an optional "(optional)"/"(opcional)"
/// marker in `contentSecondary`. Excluded from semantics: the control reads it as its own name.
class CbFieldLabel extends StatelessWidget {
  /// Creates a label.
  const CbFieldLabel(this.text, {super.key, this.optional = false, this.enabled = true});

  /// The label: "Email" / "Correo electrónico".
  final String text;

  /// Appends the localized optional marker.
  final bool optional;

  /// False draws the label in `contentDisabled`.
  final bool enabled;

  /// The localized optional marker, for controls that build their own spoken name.
  static String optionalMarker(BuildContext context) => const CbCopy('(optional)', '(opcional)').of(context);

  @override
  Widget build(BuildContext context) {
    final c = context.cb;
    return ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsets.only(bottom: CbSpace.s200),
        child: Text.rich(
          TextSpan(children: [
            TextSpan(text: text),
            if (optional)
              TextSpan(
                text: ' ${optionalMarker(context)}',
                style: CbType.paragraphSmall.copyWith(color: enabled ? c.contentSecondary : c.contentDisabled),
              ),
          ]),
          style: CbType.labelMedium.copyWith(color: enabled ? c.contentPrimary : c.contentDisabled),
        ),
      ),
    );
  }
}

/// The line under an input: the helper text, or an error or success message led by its icon so
/// the state never depends on color alone, plus an optional end-aligned counter ("12/80").
///
/// The text is excluded from semantics, because fields put it in their own hint; an error is
/// announced once when it appears (see [CbFieldMessage.announceChange]).
class CbFieldMessage extends StatelessWidget {
  /// Creates a message line.
  const CbFieldMessage({super.key, this.status = CbFieldStatus.none, this.message, this.counter, this.enabled = true});

  /// Which color and icon to use.
  final CbFieldStatus status;

  /// Helper, error or success text.
  final String? message;

  /// End-aligned counter text, in tabular figures.
  final String? counter;

  /// False draws the line in `contentDisabled`.
  final bool enabled;

  /// Announces [error] politely when it appears or changes, so a screen reader hears validation
  /// that arrives while the user is still in the field. Call from `didUpdateWidget`.
  static void announceChange(BuildContext context, String? oldError, String? error) {
    if (error != null && error != oldError) cbAnnounce(context, error);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.cb;
    final color = !enabled
        ? c.contentDisabled
        : switch (status) {
            CbFieldStatus.error => c.negative,
            CbFieldStatus.success => c.positive,
            CbFieldStatus.none => c.contentSecondary,
          };
    final text = message;
    return ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsets.only(top: CbSpace.s200),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (status != CbFieldStatus.none && text != null) ...[
            Icon(
              status == CbFieldStatus.error ? Icons.error_rounded : Icons.check_circle_rounded,
              size: CbSize.iconSmall,
              color: color,
            ),
            const SizedBox(width: CbSpace.s100),
          ],
          Expanded(child: Text(text ?? '', style: CbType.paragraphXsmall.copyWith(color: color))),
          if (counter != null) ...[
            const SizedBox(width: CbSpace.s200),
            Text(counter!, style: CbType.tabular(CbType.paragraphXsmall).copyWith(color: c.contentSecondary)),
          ],
        ]),
      ),
    );
  }
}

/// A 20px icon button inside a field box (clear, show password, open menu) with a full 44px hit
/// area that carries its own end inset. Used by the fields of this section.
class CbFieldAction extends StatelessWidget {
  /// Creates an inline action; [onPressed] null hides nothing but disables it.
  const CbFieldAction({super.key, required this.icon, required this.semanticLabel, required this.onPressed});

  /// The 20px glyph, `Icons.*_rounded`.
  final IconData icon;

  /// Spoken name: "Clear" / "Borrar".
  final String semanticLabel;

  /// Called on tap, Enter or Space.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => CbPressable(
        onPressed: onPressed,
        semanticLabel: semanticLabel,
        excludeSemantics: true,
        borderRadius: BorderRadius.circular(CbRadius.r200),
        builder: (context, s) => SizedBox(
          width: CbSize.touchTarget,
          height: CbSize.touchTarget,
          child: Icon(
            icon,
            size: CbSize.iconMedium,
            color: !s.enabled
                ? context.cb.contentDisabled
                : s.hovered || s.pressed || s.focused
                    ? context.cb.contentPrimary
                    : context.cb.contentSecondary,
          ),
        ),
      );
}
