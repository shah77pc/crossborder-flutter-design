import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/theme.dart';
import '../../foundation/tokens.dart';

/// How a [CbModalRoute] enters and leaves.
enum CbModalMotion {
  /// Fades in while growing from 96% (dialogs, the lightbox): `duration-moderate` / `easing-enter`
  /// in, `duration-fast` / `easing-exit` out.
  fade,

  /// Rises from the bottom edge (bottom sheets, phone search): `duration-sheet` / `easing-sheet`
  /// in, `duration-moderate` / `easing-exit` out.
  rise,

  /// Slides in from the end edge (side sheets): same timing as [rise].
  slideEnd,
}

// Dialogs grow from this scale as they fade in.
const double _fadeFromScale = 0.96;

/// The modal route every CrossBorder overlay uses: dialogs, sheets, the photo lightbox, full-screen
/// phone search.
///
/// It dims the page with `background-overlay`, keeps keyboard focus and screen-reader focus inside
/// the overlay, closes on Escape and on a barrier tap when [dismissible], and returns focus to the
/// control that opened it. Its motion collapses to an instant cut under reduced motion. Usually
/// shown with [showCbModal].
class CbModalRoute<T> extends PopupRoute<T> {
  /// Creates the route. Durations and the barrier color are read from the opener's context by
  /// [showCbModal]; pass them yourself when pushing the route directly.
  CbModalRoute({
    required this.builder,
    required Color barrierColor,
    required Duration enterDuration,
    required Duration exitDuration,
    this.dismissible = true,
    this.fullScreen = false,
    this.motion = CbModalMotion.fade,
    this.semanticLabel,
    super.settings,
  })  : _barrierColor = barrierColor,
        _enterDuration = enterDuration,
        _exitDuration = exitDuration;

  /// Builds the overlay content. Dialogs and sheets place themselves; full-screen content fills
  /// the screen.
  final WidgetBuilder builder;

  /// Closes on Escape and on a tap on the barrier.
  final bool dismissible;

  /// Covers the whole screen with no barrier (lightbox, phone search).
  final bool fullScreen;

  /// Enter and exit motion.
  final CbModalMotion motion;

  /// Names the overlay for screen readers ("Share this home" / "Compartir este departamento").
  final String? semanticLabel;

  final Color _barrierColor;
  final Duration _enterDuration;
  final Duration _exitDuration;

  @override
  Color? get barrierColor => fullScreen ? null : _barrierColor;

  @override
  bool get barrierDismissible => dismissible;

  @override
  String? get barrierLabel => semanticLabel;

  @override
  Duration get transitionDuration => _enterDuration;

  @override
  Duration get reverseTransitionDuration => _exitDuration;

  @override
  Widget buildPage(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation) {
    Widget page = FocusScope(
      autofocus: true,
      child: Semantics(
        scopesRoute: true,
        namesRoute: semanticLabel != null,
        explicitChildNodes: true,
        label: semanticLabel,
        child: Builder(builder: builder),
      ),
    );
    // The shortcut sits above the scope, so Escape works even when the scope itself holds focus
    // (an overlay with nothing focusable inside).
    if (dismissible) {
      page = CallbackShortcuts(
        bindings: {const SingleActivator(LogicalKeyboardKey.escape): () => Navigator.of(context).maybePop()},
        child: page,
      );
    }
    return page;
  }

  @override
  Widget buildTransitions(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation, Widget child) {
    if (_enterDuration == Duration.zero && _exitDuration == Duration.zero) return child;
    switch (motion) {
      case CbModalMotion.fade:
        final curved = CurvedAnimation(parent: animation, curve: CbEasing.enter, reverseCurve: CbEasing.exit);
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(scale: Tween(begin: _fadeFromScale, end: 1.0).animate(curved), child: child),
        );
      case CbModalMotion.rise:
        final curved = CurvedAnimation(parent: animation, curve: CbEasing.sheet, reverseCurve: CbEasing.exit);
        return SlideTransition(position: Tween(begin: const Offset(0, 1), end: Offset.zero).animate(curved), child: child);
      case CbModalMotion.slideEnd:
        final curved = CurvedAnimation(parent: animation, curve: CbEasing.sheet, reverseCurve: CbEasing.exit);
        final rtl = Directionality.of(context) == TextDirection.rtl;
        return SlideTransition(position: Tween(begin: Offset(rtl ? -1 : 1, 0), end: Offset.zero).animate(curved), child: child);
    }
  }
}

/// Shows [builder] in a [CbModalRoute] on the root navigator and completes with the value it
/// pops. Timing follows [motion] and turns off under reduced motion.
///
/// ```dart
/// final ok = await showCbModal<bool>(context, builder: (context) => const MyPanel());
/// ```
Future<T?> showCbModal<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool dismissible = true,
  bool fullScreen = false,
  CbModalMotion motion = CbModalMotion.fade,
  String? semanticLabel,
  RouteSettings? settings,
}) {
  final enter = context.cbDuration(motion == CbModalMotion.fade ? CbDuration.moderate : CbDuration.sheet);
  final exit = context.cbDuration(motion == CbModalMotion.fade ? CbDuration.fast : CbDuration.moderate);
  return Navigator.of(context, rootNavigator: true).push(CbModalRoute<T>(
    builder: builder,
    barrierColor: context.cb.backgroundOverlay,
    enterDuration: enter,
    exitDuration: exit,
    dismissible: dismissible,
    fullScreen: fullScreen,
    motion: motion,
    semanticLabel: semanticLabel,
    settings: settings,
  ));
}
