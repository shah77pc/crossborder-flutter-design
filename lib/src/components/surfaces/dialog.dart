import 'package:flutter/material.dart';

import '../../foundation/interaction.dart';
import '../../foundation/theme.dart';
import '../../foundation/tokens.dart';
import '../action/action.dart';
import 'dismiss_button.dart';
import 'modal.dart';

// Widest a dialog grows; past this, lines get too long to read.
const double _maxWidth = 480;

// Diameter of the tone disc behind a dialog's icon.
const double _iconDisc = CbSize.controlMedium;

/// A short, focused conversation that interrupts the page: confirm a cancellation, explain why a
/// date cannot be booked, ask before leaving a half-filled form.
///
/// Anatomy: optional [icon] in a tone disc, [title], optional [message], optional [child] (a field,
/// a list), and [actions] (`CbButton`s, the primary one last). Actions sit side by side and
/// stack on their own when the labels do not fit (Spanish labels run about 30% longer). Shown with
/// [showCbDialog]: it fades in over `duration-moderate`, traps focus, closes on Escape and on the
/// barrier when dismissible, and returns focus to the opener.
class CbDialog extends StatelessWidget {
  /// Creates a dialog.
  const CbDialog({super.key, required this.title, this.message, this.child, this.actions = const [], this.icon, this.destructive = false, this.onClose});

  /// A question or an outcome in sentence case: "Cancel this booking?" / "¿Cancelar esta reserva?".
  final String title;

  /// One or two sentences of consequence: what happens, what it costs.
  final String? message;

  /// Extra content under the message.
  final Widget? child;

  /// One to three `CbButton`s; put the primary action last.
  final List<Widget> actions;

  /// An icon that frames the moment (warning, calendar, lock).
  final IconData? icon;

  /// Frames the icon in the negative tone for irreversible actions; pair with a destructive button.
  final bool destructive;

  /// Shows a close button in the top corner.
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final c = context.cb;
    final tone = cbToneColors(context, destructive ? CbTone.negative : CbTone.neutral);
    final media = MediaQuery.of(context);
    return Center(
      child: Padding(
        padding: EdgeInsets.fromLTRB(CbSpace.s400, CbSpace.s400 + media.padding.top, CbSpace.s400, CbSpace.s400 + media.viewInsets.bottom + media.padding.bottom),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _maxWidth),
          child: Semantics(
            namesRoute: true,
            label: title,
            explicitChildNodes: true,
            child: Material(
              type: MaterialType.transparency,
              child: DecoratedBox(
                decoration: BoxDecoration(color: c.backgroundSecondary, borderRadius: BorderRadius.circular(CbRadius.r400), boxShadow: context.cbShadows.s300),
                child: Stack(children: [
                  SingleChildScrollView(
                    padding: const EdgeInsets.all(CbSpace.s600),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                      if (icon != null) ...[
                        Container(
                          width: _iconDisc,
                          height: _iconDisc,
                          decoration: BoxDecoration(color: tone.background, shape: BoxShape.circle),
                          child: Icon(icon, size: CbSize.iconLarge, color: tone.foreground),
                        ),
                        const SizedBox(height: CbSpace.s400),
                      ],
                      Padding(
                        // Clears the close button.
                        padding: EdgeInsetsDirectional.only(end: onClose == null ? 0 : CbSpace.s800),
                        child: Semantics(header: true, child: Text(title, style: CbType.headingMedium.copyWith(color: c.contentPrimary))),
                      ),
                      if (message != null) ...[
                        const SizedBox(height: CbSpace.s200),
                        Text(message!, style: CbType.paragraphMedium.copyWith(color: c.contentSecondary)),
                      ],
                      if (child != null) ...[const SizedBox(height: CbSpace.s400), child!],
                      if (actions.isNotEmpty) ...[
                        const SizedBox(height: CbSpace.s600),
                        CbButtonGroup(children: actions),
                      ],
                    ]),
                  ),
                  if (onClose != null)
                    PositionedDirectional(top: CbSpace.s200, end: CbSpace.s200, child: CbDismissButton(onPressed: onClose!)),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Shows a [CbDialog] (or any widget [builder] returns) in a [CbModalRoute] with the fade motion,
/// and completes with the value it pops.
///
/// ```dart
/// final cancel = await showCbDialog<bool>(
///   context,
///   builder: (context) => CbDialog(
///     title: 'Cancel this booking?',
///     message: 'Your dates go back on the calendar.',
///     destructive: true,
///     actions: [
///       CbButton(label: 'Keep booking', kind: CbButtonKind.secondary, onPressed: () => Navigator.pop(context, false)),
///       CbButton(label: 'Cancel booking', kind: CbButtonKind.destructive, onPressed: () => Navigator.pop(context, true)),
///     ],
///   ),
/// );
/// ```
Future<T?> showCbDialog<T>(BuildContext context, {required WidgetBuilder builder, bool dismissible = true}) =>
    showCbModal<T>(context, builder: builder, dismissible: dismissible, motion: CbModalMotion.fade);
