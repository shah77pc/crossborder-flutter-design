import 'dart:math' as math;
import 'dart:ui' show Color;

// WCAG 2 contrast and OKLab/OKLCH color math (OKLab by Björn Ottosson). Components use these to
// check pairings at build time and to derive hover or text-safe variants of a fill.

double _linear(double channel) =>
    channel <= 0.04045 ? channel / 12.92 : math.pow((channel + 0.055) / 1.055, 2.4).toDouble();

double _gamma(double channel) =>
    channel <= 0.0031308 ? 12.92 * channel : 1.055 * math.pow(channel, 1 / 2.4) - 0.055;

double _cubeRoot(double x) => x < 0 ? -math.pow(-x, 1 / 3).toDouble() : math.pow(x, 1 / 3).toDouble();

/// WCAG 2 relative luminance of [color], ignoring alpha (0 for black, 1 for white).
double cbRelativeLuminance(Color color) =>
    0.2126 * _linear(color.r) + 0.7152 * _linear(color.g) + 0.0722 * _linear(color.b);

/// WCAG 2 contrast ratio between two opaque colors, from 1 (none) to 21 (black on white).
///
/// Text needs 4.5 (3 for 18px+ or 14px+ bold), icons, borders and focus rings need 3.
double cbContrastRatio(Color a, Color b) {
  final la = cbRelativeLuminance(a), lb = cbRelativeLuminance(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

/// The OKLab components of [color]: lightness from 0 to 1, then the a and b axes.
(double, double, double) cbToOklab(Color color) {
  final r = _linear(color.r), g = _linear(color.g), b = _linear(color.b);
  final l = _cubeRoot(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b);
  final m = _cubeRoot(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b);
  final s = _cubeRoot(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b);
  return (
    0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
    1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
    0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s,
  );
}

/// The sRGB color for OKLab [lightness], [a] and [b], clamped into gamut.
Color cbFromOklab(double lightness, double a, double b, {double alpha = 1}) {
  final l = math.pow(lightness + 0.3963377774 * a + 0.2158037573 * b, 3).toDouble();
  final m = math.pow(lightness - 0.1055613458 * a - 0.0638541728 * b, 3).toDouble();
  final s = math.pow(lightness - 0.0894841775 * a - 1.2914855480 * b, 3).toDouble();
  double channel(double v) => _gamma(v).clamp(0.0, 1.0);
  return Color.from(
    alpha: alpha,
    red: channel(4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s),
    green: channel(-1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s),
    blue: channel(-0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s),
  );
}

/// Interpolates from [a] to [b] in OKLCH along the shorter hue arc, so brass to slate passes
/// through clean hues instead of muddy grays. A near-gray end borrows the other end's hue.
Color cbLerpOklch(Color a, Color b, double t) {
  if (t <= 0) return a;
  if (t >= 1) return b;
  final (l1, a1, b1) = cbToOklab(a);
  final (l2, a2, b2) = cbToOklab(b);
  final c1 = math.sqrt(a1 * a1 + b1 * b1), c2 = math.sqrt(a2 * a2 + b2 * b2);
  var h1 = math.atan2(b1, a1), h2 = math.atan2(b2, a2);
  // Below this chroma a color reads as gray and its hue angle is noise.
  const grayChroma = 0.02;
  if (c1 < grayChroma) h1 = h2;
  if (c2 < grayChroma) h2 = h1;
  var dh = h2 - h1;
  if (dh > math.pi) dh -= 2 * math.pi;
  if (dh < -math.pi) dh += 2 * math.pi;
  final l = l1 + (l2 - l1) * t;
  final c = c1 + (c2 - c1) * t;
  final h = h1 + dh * t;
  return cbFromOklab(l, c * math.cos(h), c * math.sin(h), alpha: a.a + (b.a - a.a) * t);
}

/// [color], moved in OKLab lightness away from [ground] just far enough to reach [minRatio]
/// against it. Hue and chroma are kept; black or white is the last resort.
Color cbEnsureContrast(Color color, Color ground, double minRatio) {
  if (cbContrastRatio(color, ground) >= minRatio) return color;
  final (l, a, b) = cbToOklab(color);
  // Grounds darker than mid gray push the color lighter, lighter grounds push it darker.
  final lighten = cbRelativeLuminance(ground) < 0.18;
  for (var step = 1; step <= 50; step++) {
    final next = (lighten ? l + step * 0.02 : l - step * 0.02).clamp(0.0, 1.0);
    final candidate = cbFromOklab(next, a, b, alpha: color.a);
    if (cbContrastRatio(candidate, ground) >= minRatio) return candidate;
  }
  return lighten ? const Color(0xFFFFFFFF) : const Color(0xFF000000);
}

/// Black or white, whichever contrasts more with [fill]: the label color for an arbitrary fill.
Color cbOnColor(Color fill) =>
    cbContrastRatio(fill, const Color(0xFFFFFFFF)) >= cbContrastRatio(fill, const Color(0xFF000000))
        ? const Color(0xFFFFFFFF)
        : const Color(0xFF000000);
