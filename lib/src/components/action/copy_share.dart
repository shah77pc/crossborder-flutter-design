import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/interaction.dart';
import '../../foundation/locale.dart';
import 'button.dart';
import 'icon_button.dart';

// How long the "Copied" confirmation stays before the button returns to rest.
const Duration _confirmHold = Duration(seconds: 2);

CbIconButtonKind _iconKind(CbButtonKind kind) => switch (kind) {
      CbButtonKind.primary => CbIconButtonKind.primary,
      CbButtonKind.signature => CbIconButtonKind.signature,
      CbButtonKind.tertiary => CbIconButtonKind.tertiary,
      CbButtonKind.onPhoto => CbIconButtonKind.onPhoto,
      CbButtonKind.secondary || CbButtonKind.destructive => CbIconButtonKind.secondary,
    };

/// Copies [text] to the clipboard and confirms it in place: the glyph turns into a check and the
/// label into "Copied" / "Copiado" for two seconds, announced to screen readers.
///
/// Use it for values guests type elsewhere: the Bitcoin address, the WhatsApp number, a link.
class CbCopyButton extends StatefulWidget {
  /// Creates a copy button.
  const CbCopyButton({
    super.key,
    required this.text,
    this.label,
    this.semanticLabel,
    this.kind = CbButtonKind.secondary,
    this.size = CbButtonSize.small,
    this.iconOnly = false,
    this.onCopied,
  });

  /// The exact text to copy.
  final String text;

  /// Visible label; defaults to "Copy" / "Copiar".
  final String? label;

  /// Names what is copied, for assistive tech: "Copy Bitcoin address" / "Copiar dirección de
  /// Bitcoin". Required in practice when [iconOnly].
  final String? semanticLabel;

  /// Visual weight.
  final CbButtonKind kind;

  /// Button size.
  final CbButtonSize size;

  /// Shows only the glyph, as a [CbIconButton].
  final bool iconOnly;

  /// Called after the text reached the clipboard.
  final VoidCallback? onCopied;

  @override
  State<CbCopyButton> createState() => _CbCopyButtonState();
}

class _CbCopyButtonState extends State<CbCopyButton> {
  bool _copied = false;
  Timer? _reset;

  @override
  void dispose() {
    _reset?.cancel();
    super.dispose();
  }

  Future<void> _copy() async {
    try {
      await Clipboard.setData(ClipboardData(text: widget.text));
    } on PlatformException {
      // The browser or OS refused the clipboard: say so instead of confirming.
      if (mounted) cbAnnounce(context, const CbCopy("Couldn't copy", 'No se pudo copiar').of(context), assertive: true);
      return;
    }
    if (!mounted) return;
    setState(() => _copied = true);
    cbAnnounce(context, const CbCopy('Copied', 'Copiado').of(context));
    widget.onCopied?.call();
    _reset?.cancel();
    _reset = Timer(_confirmHold, () {
      if (mounted) setState(() => _copied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final copied = const CbCopy('Copied', 'Copiado').of(context);
    final label = widget.label ?? const CbCopy('Copy', 'Copiar').of(context);
    final spoken = widget.semanticLabel ?? label;
    if (widget.iconOnly) {
      return CbIconButton(
        icon: _copied ? Icons.check_rounded : Icons.content_copy_rounded,
        semanticLabel: _copied ? copied : spoken,
        onPressed: _copy,
        kind: _iconKind(widget.kind),
        size: widget.size,
      );
    }
    return CbButton(
      label: _copied ? copied : label,
      onPressed: _copy,
      kind: widget.kind,
      size: widget.size,
      leadingIcon: _copied ? Icons.check_rounded : Icons.content_copy_rounded,
      semanticLabel: _copied ? copied : spoken,
    );
  }
}

/// What a share attempt ended with, reported by [CbShareButton.onShare].
enum CbShareOutcome {
  /// The platform share sheet took it (including the guest dismissing the sheet).
  shared,

  /// No share sheet: the link was copied to the clipboard instead.
  copied,

  /// Neither worked.
  failed,
}

/// Shares a page through the platform, which the app does in [onShare], and confirms the result
/// in place: "Link copied" / "Enlace copiado" when the app fell back to the clipboard, a spoken
/// "Couldn't share" / "No se pudo compartir" when nothing worked.
///
/// The package stays platform-free: [onShare] calls the app's share bridge and returns the
/// [CbShareOutcome]. While it runs, the labeled button shows its loading state.
class CbShareButton extends StatefulWidget {
  /// Creates a share button; [onShare] null shows the disabled state.
  const CbShareButton({
    super.key,
    required this.onShare,
    this.label,
    this.semanticLabel,
    this.kind = CbButtonKind.secondary,
    this.size = CbButtonSize.small,
    this.iconOnly = false,
  });

  /// Runs the share and reports how it ended.
  final Future<CbShareOutcome> Function()? onShare;

  /// Visible label; defaults to "Share" / "Compartir".
  final String? label;

  /// Names what is shared: "Share Sample apartment" / "Compartir Departamento de ejemplo".
  final String? semanticLabel;

  /// Visual weight.
  final CbButtonKind kind;

  /// Button size.
  final CbButtonSize size;

  /// Shows only the glyph, as a [CbIconButton]: the gallery and listing headers.
  final bool iconOnly;

  @override
  State<CbShareButton> createState() => _CbShareButtonState();
}

class _CbShareButtonState extends State<CbShareButton> {
  bool _busy = false;
  bool _copied = false;
  Timer? _reset;

  @override
  void dispose() {
    _reset?.cancel();
    super.dispose();
  }

  Future<void> _share() async {
    final onShare = widget.onShare;
    if (onShare == null || _busy) return;
    setState(() => _busy = true);
    var outcome = CbShareOutcome.failed;
    try {
      outcome = await onShare();
    } on Exception {
      // A bridge that throws counts as a failed share; the guest hears why below.
      outcome = CbShareOutcome.failed;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (!mounted) return;
    switch (outcome) {
      case CbShareOutcome.shared:
        break;
      case CbShareOutcome.copied:
        setState(() => _copied = true);
        cbAnnounce(context, const CbCopy('Link copied', 'Enlace copiado').of(context));
        _reset?.cancel();
        _reset = Timer(_confirmHold, () {
          if (mounted) setState(() => _copied = false);
        });
      case CbShareOutcome.failed:
        cbAnnounce(context, const CbCopy("Couldn't share", 'No se pudo compartir').of(context), assertive: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final copied = const CbCopy('Link copied', 'Enlace copiado').of(context);
    final label = widget.label ?? const CbCopy('Share', 'Compartir').of(context);
    final spoken = widget.semanticLabel ?? label;
    final press = widget.onShare == null ? null : _share;
    if (widget.iconOnly) {
      return CbIconButton(
        icon: _copied ? Icons.check_rounded : Icons.ios_share_rounded,
        semanticLabel: _copied ? copied : spoken,
        onPressed: press,
        kind: _iconKind(widget.kind),
        size: widget.size,
      );
    }
    return CbButton(
      label: _copied ? copied : label,
      onPressed: press,
      loading: _busy,
      kind: widget.kind,
      size: widget.size,
      leadingIcon: _copied ? Icons.check_rounded : Icons.ios_share_rounded,
      semanticLabel: _copied ? copied : spoken,
    );
  }
}
