import 'dart:async';
import 'dart:collection';

import 'package:flutter/material.dart';

import '../../foundation/interaction.dart';
import '../../foundation/theme.dart';
import '../../foundation/tokens.dart';

// Widest a toast grows.
const double _maxWidth = 560;

// How far a toast travels while it fades in.
const double _travel = CbSpace.s400;

/// A brief confirmation of something the guest just did: "Saved to your list" / "Guardado en tu
/// lista", "Link copied" / "Enlace copiado", "You can compare up to 3 homes" / "Puedes comparar
/// hasta 3 departamentos".
///
/// An inverse pill (drawn in [CbThemeIsland.inverse]) with an optional icon (a [tone] other than neutral brings its icon) and at most
/// one action ("Undo" / "Deshacer"). Show it with [showCbToast], which queues it, announces it and
/// takes it away on its own.
class CbToast extends StatelessWidget {
  /// Creates a toast; usually shown with [showCbToast].
  const CbToast({super.key, required this.message, this.tone = CbTone.neutral, this.icon, this.actionLabel, this.onAction});

  /// One short sentence, past tense for confirmations.
  final String message;

  /// Picks the default icon (positive check, warning clock, negative alert) and how urgently the
  /// message is announced (negative is assertive).
  final CbTone tone;

  /// Overrides the tone's icon.
  final IconData? icon;

  /// One action: "Undo" / "Deshacer", "View" / "Ver".
  final String? actionLabel;

  /// Called by the action.
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final glyph = icon ?? (tone == CbTone.neutral ? null : cbToneIcon(tone));
    // The flipped palette: the pill is the inverse ground, and text, hover fills and the action's
    // focus ring all keep their contrast on it.
    return CbThemeIsland.inverse(child: Builder(builder: (context) => _pill(context, glyph)));
  }

  Widget _pill(BuildContext context, IconData? glyph) {
    final c = context.cb;
    return Semantics(
      container: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: CbSize.controlMedium, maxWidth: _maxWidth),
        padding: EdgeInsetsDirectional.only(start: CbSpace.s400, end: actionLabel == null ? CbSpace.s400 : CbSpace.s100),
        decoration: BoxDecoration(color: c.backgroundPrimary, borderRadius: BorderRadius.circular(CbRadius.r300), boxShadow: context.cbShadows.s300),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (glyph != null) ...[Icon(glyph, size: CbSize.iconMedium, color: c.contentPrimary), const SizedBox(width: CbSpace.s300)],
          Flexible(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: CbSpace.s300),
              child: Text(message, style: CbType.paragraphSmall.copyWith(color: c.contentPrimary)),
            ),
          ),
          if (actionLabel != null) ...[
            const SizedBox(width: CbSpace.s200),
            CbPressable(
              onPressed: onAction,
              semanticLabel: actionLabel,
              excludeSemantics: true,
              borderRadius: BorderRadius.circular(CbRadius.r200),
              builder: (context, s) => AnimatedContainer(
                duration: context.cbDuration(CbDuration.fast),
                curve: CbEasing.standard,
                padding: const EdgeInsets.symmetric(horizontal: CbSpace.s300, vertical: CbSpace.s200),
                decoration: BoxDecoration(
                  color: s.pressed ? c.accentSubtle : (s.hovered ? c.backgroundTertiary : c.backgroundTertiary.withValues(alpha: 0)),
                  borderRadius: BorderRadius.circular(CbRadius.r200),
                ),
                child: Text(actionLabel!, maxLines: 1, style: CbType.labelMedium.copyWith(color: c.contentPrimary)),
              ),
            ),
          ],
        ]),
      ),
    );
  }
}

/// Controls a toast shown by [showCbToast].
class CbToastHandle {
  CbToastHandle._();

  final Completer<void> _closed = Completer<void>();
  VoidCallback? _dismiss;
  bool _cancelled = false;

  /// Completes when the toast has left the screen (or was dropped from the queue).
  Future<void> get closed => _closed.future;

  /// Takes the toast away now, or drops it from the queue if it has not shown yet.
  void dismiss() {
    final dismiss = _dismiss;
    if (dismiss != null) {
      dismiss();
    } else {
      _cancelled = true;
    }
  }

  void _finish() {
    if (!_closed.isCompleted) _closed.complete();
  }
}

class _ToastRequest {
  _ToastRequest({required this.toast, required this.hold, required this.handle});

  final CbToast toast;
  final Duration hold;
  final CbToastHandle handle;
}

// Pending toasts per overlay, shown one at a time. Kept per overlay (and dropped with it), so a
// torn-down app or test never leaves a stuck queue behind.
class _ToastQueue {
  final Queue<_ToastRequest> pending = Queue();
  bool showing = false;
}

final Expando<_ToastQueue> _queues = Expando('CbToast queues');

/// Shows a [CbToast] near the top of the screen, one at a time, and announces its message
/// (politely; assertively for [CbTone.negative]). It fades and slides in over
/// `duration-moderate` / `easing-enter`, stays for [hold] (`duration-toast-hold`, 4 s) while the
/// pointer is away and its action is not focused, and leaves over `duration-fast` /
/// `easing-exit`. Under reduced motion it appears and leaves at once. Needs no host widget.
///
/// Keep the action available elsewhere too (a toast is easy to miss).
///
/// ```dart
/// showCbToast(context, message: 'Saved to your list', actionLabel: 'Undo', onAction: undo);
/// ```
CbToastHandle showCbToast(
  BuildContext context, {
  required String message,
  CbTone tone = CbTone.neutral,
  IconData? icon,
  String? actionLabel,
  VoidCallback? onAction,
  Duration hold = CbDuration.toastHold,
}) {
  final overlay = Overlay.of(context, rootOverlay: true);
  final queue = _queues[overlay] ??= _ToastQueue();
  final handle = CbToastHandle._();
  queue.pending.add(_ToastRequest(
    toast: CbToast(message: message, tone: tone, icon: icon, actionLabel: actionLabel, onAction: onAction),
    hold: hold,
    handle: handle,
  ));
  if (!queue.showing) _showNext(overlay, queue);
  return handle;
}

void _showNext(OverlayState overlay, _ToastQueue queue) {
  while (queue.pending.isNotEmpty && queue.pending.first.handle._cancelled) {
    queue.pending.removeFirst().handle._finish();
  }
  if (!overlay.mounted || queue.pending.isEmpty) {
    queue.showing = false;
    for (final r in queue.pending) {
      r.handle._finish();
    }
    queue.pending.clear();
    return;
  }
  queue.showing = true;
  final request = queue.pending.removeFirst();
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (context) => _ToastHost(
      request: request,
      onDone: () {
        entry.remove();
        entry.dispose();
        request.handle._finish();
        _showNext(overlay, queue);
      },
    ),
  );
  overlay.insert(entry);
}

// Owns one shown toast: its motion, its hold timer and the announcement.
class _ToastHost extends StatefulWidget {
  const _ToastHost({required this.request, required this.onDone});

  final _ToastRequest request;
  final VoidCallback onDone;

  @override
  State<_ToastHost> createState() => _ToastHostState();
}

class _ToastHostState extends State<_ToastHost> with SingleTickerProviderStateMixin {
  late final AnimationController _motion = AnimationController(vsync: this)
    ..addStatusListener((status) {
      if (status == AnimationStatus.dismissed && _closing && mounted) widget.onDone();
    });
  Timer? _timer;
  bool _started = false;
  bool _closing = false;
  bool _hovered = false;
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    widget.request.handle._dismiss = _close;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final toast = widget.request.toast;
    cbAnnounce(context, [toast.message, ?toast.actionLabel].join('. '), assertive: toast.tone == CbTone.negative);
    _motion.duration = context.cbDuration(CbDuration.moderate);
    _motion.reverseDuration = context.cbDuration(CbDuration.fast);
    _motion.forward();
    _restartTimer();
  }

  void _restartTimer() {
    _timer?.cancel();
    if (_closing || _hovered || _focused) return;
    _timer = Timer(widget.request.hold, _close);
  }

  void _close() {
    if (_closing || !mounted) return;
    _closing = true;
    _timer?.cancel();
    if (_motion.value == 0) {
      widget.onDone();
    } else {
      _motion.reverse();
    }
  }

  @override
  void dispose() {
    widget.request.handle._dismiss = null;
    _timer?.cancel();
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final toast = widget.request.toast;
    final onAction = toast.onAction;
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(CbSpace.s400),
          child: Center(
            child: AnimatedBuilder(
              animation: _motion,
              builder: (context, child) {
                final t = (_motion.status == AnimationStatus.reverse ? CbEasing.exit : CbEasing.enter).transform(_motion.value);
                return Opacity(opacity: t, child: Transform.translate(offset: Offset(0, -_travel * (1 - t)), child: child));
              },
              child: MouseRegion(
                onEnter: (_) {
                  _hovered = true;
                  _restartTimer();
                },
                onExit: (_) {
                  _hovered = false;
                  _restartTimer();
                },
                child: Focus(
                  canRequestFocus: false,
                  skipTraversal: true,
                  onFocusChange: (f) {
                    _focused = f;
                    _restartTimer();
                  },
                  child: Material(
                    type: MaterialType.transparency,
                    child: CbToast(
                      message: toast.message,
                      tone: toast.tone,
                      icon: toast.icon,
                      actionLabel: toast.actionLabel,
                      onAction: onAction == null
                          ? null
                          : () {
                              onAction();
                              _close();
                            },
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
