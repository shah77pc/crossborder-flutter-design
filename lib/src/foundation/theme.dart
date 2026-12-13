import 'package:flutter/material.dart';

import 'tokens.dart';

/// Theme extension carrying the active CrossBorder colors and shadows. Read it through
/// `context.cb` and `context.cbShadows` rather than directly.
@immutable
class CbThemeExt extends ThemeExtension<CbThemeExt> {
  /// Creates the extension for one palette.
  const CbThemeExt({required this.colors, required this.shadows, required this.brightness});

  /// The semantic color roles.
  final CbColors colors;

  /// The elevation shadows that suit [colors].
  final CbShadows shadows;

  /// Whether [colors] is the dark or the light palette.
  final Brightness brightness;

  @override
  CbThemeExt copyWith({CbColors? colors, CbShadows? shadows, Brightness? brightness}) => CbThemeExt(
        colors: colors ?? this.colors,
        shadows: shadows ?? this.shadows,
        brightness: brightness ?? this.brightness,
      );

  @override
  CbThemeExt lerp(covariant CbThemeExt? other, double t) {
    if (other == null) return this;
    return CbThemeExt(
      colors: CbColors.lerp(colors, other.colors, t),
      shadows: t < 0.5 ? shadows : other.shadows,
      brightness: t < 0.5 ? brightness : other.brightness,
    );
  }
}

/// Material [ThemeData] whose color scheme, text theme and extension follow CrossBorder tokens,
/// so stock Material widgets placed inside the app (scrollbars, selection handles, the text
/// cursor) match the system.
///
/// [colors] replaces the built-in palette for [brightness], e.g. a palette tuned by the server.
ThemeData cbThemeData(Brightness brightness, {CbColors? colors}) {
  final dark = brightness == Brightness.dark;
  final c = colors ?? (dark ? CbColors.dark : CbColors.light);
  final shadows = dark ? CbShadows.dark : CbShadows.light;
  TextStyle s(TextStyle style, [Color? color]) => style.copyWith(color: color ?? c.contentPrimary);
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    fontFamily: 'packages/${CbType.package}/Inter',
    scaffoldBackgroundColor: c.backgroundPrimary,
    canvasColor: c.backgroundPrimary,
    dividerColor: c.borderOpaque,
    // Every CrossBorder control draws its own hover and press fills.
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    hoverColor: Colors.transparent,
    focusColor: Colors.transparent,
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: c.contentPrimary,
      selectionColor: c.brand.withValues(alpha: 0.32),
      selectionHandleColor: c.contentBrand,
    ),
    colorScheme: ColorScheme(
      brightness: brightness,
      primary: c.accent,
      onPrimary: c.contentOnAccent,
      secondary: c.signature,
      onSecondary: c.contentOnSignature,
      tertiary: c.brand,
      onTertiary: CbPalette.white,
      error: c.negative,
      onError: c.contentInverse,
      surface: c.backgroundPrimary,
      onSurface: c.contentPrimary,
      onSurfaceVariant: c.contentSecondary,
      surfaceContainerLow: c.backgroundSecondary,
      surfaceContainer: c.backgroundSecondary,
      surfaceContainerHighest: c.backgroundTertiary,
      outline: c.borderInput,
      outlineVariant: c.borderOpaque,
      inverseSurface: c.backgroundInverse,
      onInverseSurface: c.contentInverse,
      scrim: c.backgroundOverlay,
      shadow: CbPalette.black,
    ),
    textTheme: TextTheme(
      displayLarge: s(CbType.displayLarge),
      displayMedium: s(CbType.displayMedium),
      displaySmall: s(CbType.displaySmall),
      headlineLarge: s(CbType.headingXlarge),
      headlineMedium: s(CbType.headingLarge),
      headlineSmall: s(CbType.headingMedium),
      titleLarge: s(CbType.headingMedium),
      titleMedium: s(CbType.headingSmall),
      titleSmall: s(CbType.labelLarge),
      bodyLarge: s(CbType.paragraphLarge),
      bodyMedium: s(CbType.paragraphMedium),
      bodySmall: s(CbType.paragraphSmall, c.contentSecondary),
      labelLarge: s(CbType.labelLarge),
      labelMedium: s(CbType.labelMedium),
      labelSmall: s(CbType.labelSmall),
    ),
    extensions: [CbThemeExt(colors: c, shadows: shadows, brightness: brightness)],
  );
}

/// Width classes of the window, from `context.cbWindow`. See [CbBreakpoint].
enum CbWindowClass {
  /// Under 600px: phones. One column, bottom sheets, the bottom navigation.
  compact,

  /// 600 to 1023px: tablets and narrow windows. Two-column lists, side sheets.
  medium,

  /// 1024 to 1439px: desktop. List beside the map, the sticky booking aside.
  expanded,

  /// 1440px and wider: wide desktop. Content stops at `CbBreakpoint.contentMax`.
  wide;

  /// The class for a window [width] in logical pixels.
  static CbWindowClass of(double width) {
    if (width >= CbBreakpoint.wide) return CbWindowClass.wide;
    if (width >= CbBreakpoint.expanded) return CbWindowClass.expanded;
    if (width >= CbBreakpoint.medium) return CbWindowClass.medium;
    return CbWindowClass.compact;
  }

  /// True for [expanded] and [wide]: desktop layouts.
  bool get isDesktop => index >= CbWindowClass.expanded.index;
}

/// CrossBorder accessors on [BuildContext].
extension CbContext on BuildContext {
  CbThemeExt get _cbExt =>
      Theme.of(this).extension<CbThemeExt>() ??
      const CbThemeExt(colors: CbColors.light, shadows: CbShadows.light, brightness: Brightness.light);

  /// The active semantic colors. Respects [CbThemeIsland].
  CbColors get cb => _cbExt.colors;

  /// The active elevation shadows.
  CbShadows get cbShadows => _cbExt.shadows;

  /// True when the active palette is the dark one (including inside a dark [CbThemeIsland]).
  bool get cbIsDark => _cbExt.brightness == Brightness.dark;

  /// True when the user asked the system to reduce motion.
  bool get cbReduceMotion => MediaQuery.maybeDisableAnimationsOf(this) ?? false;

  /// [duration], or [Duration.zero] when the user asked to reduce motion. Pass every animation
  /// duration through it.
  Duration cbDuration(Duration duration) => cbReduceMotion ? Duration.zero : duration;

  /// The width class of the window (not of the enclosing box).
  CbWindowClass get cbWindow => CbWindowClass.of(MediaQuery.sizeOf(this).width);
}

/// The root of a CrossBorder UI: applies the theme for [brightness] and animates a theme switch
/// with `duration-slow` and `easing-standard` (instant under reduced motion).
///
/// Put it in `MaterialApp.builder`, or use [cbThemeData] for `MaterialApp.theme` and
/// `darkTheme` directly.
class CbTheme extends StatelessWidget {
  /// Creates the theme root.
  const CbTheme({super.key, this.brightness = Brightness.light, this.colors, required this.child});

  /// Light (the default) or dark.
  final Brightness brightness;

  /// Replaces the built-in palette for [brightness]; null uses [CbColors.light] or [CbColors.dark].
  final CbColors? colors;

  /// The app.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedTheme(
      data: cbThemeData(brightness, colors: colors),
      duration: context.cbDuration(CbDuration.slow),
      curve: CbEasing.standard,
      child: child,
    );
  }
}

/// Forces one palette on a subtree regardless of the app theme: the ink-and-brass chat panel,
/// the dark landing hero, bands of text over photos. Components inside read `context.cb` as
/// usual and get the island's roles, so they need no special variant.
class CbThemeIsland extends StatelessWidget {
  /// Creates an island; dark by default.
  const CbThemeIsland({super.key, this.brightness = Brightness.dark, this.colors, required this.child}) : _inverse = false;

  /// An island in the opposite palette of its surroundings: light inside a dark app, dark inside
  /// a light one. Use it for inverse surfaces with controls (a toast with an action, a tooltip
  /// with a link), so `background-primary`, `content-primary` and the `focus-ring` inside all
  /// keep their contrast on the inverse ground.
  const CbThemeIsland.inverse({super.key, this.colors, required this.child})
      : brightness = Brightness.dark,
        _inverse = true;

  /// The palette forced on [child]; ignored by [CbThemeIsland.inverse], which flips the ambient
  /// palette instead.
  final Brightness brightness;

  final bool _inverse;

  /// Replaces the built-in palette for [brightness].
  final CbColors? colors;

  /// The subtree.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final brightness = _inverse ? (context.cbIsDark ? Brightness.light : Brightness.dark) : this.brightness;
    final data = cbThemeData(brightness, colors: colors);
    final ambient = Theme.of(context);
    // Keep the ambient platform and typography adaptations, and every other ThemeExtension the
    // app registered; replace only what the palette sets.
    final theme = ambient.copyWith(
      brightness: brightness,
      colorScheme: data.colorScheme,
      textTheme: data.textTheme,
      textSelectionTheme: data.textSelectionTheme,
      scaffoldBackgroundColor: data.scaffoldBackgroundColor,
      canvasColor: data.canvasColor,
      dividerColor: data.dividerColor,
      extensions: [
        ...ambient.extensions.values.where((e) => e is! CbThemeExt),
        data.extension<CbThemeExt>()!,
      ],
    );
    return Theme(
      data: theme,
      child: DefaultTextStyle.merge(
        style: TextStyle(color: data.extension<CbThemeExt>()!.colors.contentPrimary),
        child: IconTheme.merge(data: IconThemeData(color: data.extension<CbThemeExt>()!.colors.contentPrimary), child: child),
      ),
    );
  }
}
