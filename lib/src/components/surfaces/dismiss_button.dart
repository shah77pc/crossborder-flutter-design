import 'package:flutter/material.dart';

import '../../foundation/interaction.dart';
import '../../foundation/locale.dart';
import '../../foundation/theme.dart';
import '../../foundation/tokens.dart';

/// The "Close"/"Cerrar" label every dismiss button announces.
const CbCopy cbCloseCopy = CbCopy('Close', 'Cerrar');

// Glyph-colored wash behind the glyph while hovered and pressed.
const double _hoverWash = 0.08;
const double _pressedWash = 0.16;

/// The close (X) button shared by the surfaces and feedback components: dialogs, sheet headers,
/// banners and popover cards. A 44px target around a 20px glyph, drawn in [color] so it reads on
/// toned fills where no button kind fits. Internal: not exported from the package barrel.
class CbDismissButton extends StatelessWidget {
  /// Creates a close button; [semanticLabel] defaults to "Close"/"Cerrar".
  const CbDismissButton({super.key, required this.onPressed, this.color, this.semanticLabel, this.icon = Icons.close_rounded});

  /// Closes the surface.
  final VoidCallback onPressed;

  /// Glyph color; defaults to `content-secondary`.
  final Color? color;

  /// Spoken label; defaults to "Close"/"Cerrar".
  final String? semanticLabel;

  /// The glyph; [Icons.close_rounded] unless a surface needs another (back arrow).
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final c = context.cb;
    final fg = color ?? c.contentSecondary;
    return CbPressable(
      onPressed: onPressed,
      semanticLabel: semanticLabel ?? cbCloseCopy.of(context),
      excludeSemantics: true,
      borderRadius: BorderRadius.circular(CbRadius.pill),
      builder: (context, s) => SizedBox.square(
        dimension: CbSize.touchTarget,
        child: Center(
          child: AnimatedContainer(
            duration: context.cbDuration(CbDuration.fast),
            curve: CbEasing.standard,
            width: CbSize.controlSmall,
            height: CbSize.controlSmall,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: fg.withValues(alpha: s.pressed ? _pressedWash : (s.hovered ? _hoverWash : 0)),
            ),
            child: Icon(icon, size: CbSize.iconMedium, color: fg),
          ),
        ),
      ),
    );
  }
}
