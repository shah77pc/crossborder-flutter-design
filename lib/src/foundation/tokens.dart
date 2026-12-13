import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter/painting.dart';

/// Raw brand and neutral values. Components never read these: they read the semantic roles in
/// [CbColors] through `context.cb`, so dark and light themes and dark islands stay correct.
abstract final class CbPalette {
  /// Tower-glass slate blue, the blue of a sample building's facade. 6.7:1 on white.
  static const Color slate = Color(0xFF235E98);

  /// Slate lifted for text and icons on dark grounds.
  static const Color slateLight = Color(0xFF8FB6E0);

  /// Brass for dark grounds (about 9:1 on ink).
  static const Color brassOnDark = Color(0xFFD6B675);

  /// Brass for light grounds. About 4:1 on white: graphics and large text only, never small text.
  static const Color brassOnLight = Color(0xFF9C7A3A);

  /// Ink: the near-black of text and actions in the light theme and of grounds in the dark theme.
  static const Color ink = Color(0xFF0A0D12);

  /// Paper: the near-white of light grounds and of text in the dark theme.
  static const Color paper = Color(0xFFF4F6F9);

  /// Pure white.
  static const Color white = Color(0xFFFFFFFF);

  /// Pure black.
  static const Color black = Color(0xFF000000);

  /// The messaging brand green, used only behind its glyph on WhatsApp actions.
  static const Color whatsappGreen = Color(0xFF25D366);

  /// The Bitcoin orange, used only behind its glyph on Bitcoin payment actions.
  static const Color bitcoinOrange = Color(0xFFF7931A);
}

/// Semantic color roles for one theme. Read the active set with `context.cb`; never pick a role
/// by brightness yourself, because [CbThemeIsland] can force either palette on a subtree.
///
/// Every text role keeps 4.5:1 on `backgroundPrimary` and `backgroundSecondary`; every border,
/// icon and focus role used for meaning keeps 3:1. `test/foundation/tokens_test.dart` checks it.
@immutable
class CbColors {
  /// Creates a full palette. Prefer [CbColors.light], [CbColors.dark] and [copyWith].
  const CbColors({
    required this.backgroundPrimary,
    required this.backgroundSecondary,
    required this.backgroundTertiary,
    required this.backgroundInverse,
    required this.backgroundOverlay,
    required this.backgroundOnPhoto,
    required this.contentOnPhoto,
    required this.contentPrimary,
    required this.contentSecondary,
    required this.contentTertiary,
    required this.contentPlaceholder,
    required this.contentInverse,
    required this.contentDisabled,
    required this.accent,
    required this.accentHover,
    required this.accentSubtle,
    required this.contentOnAccent,
    required this.signature,
    required this.signatureHover,
    required this.signatureSubtle,
    required this.contentOnSignature,
    required this.brand,
    required this.brandSubtle,
    required this.contentBrand,
    required this.brass,
    required this.borderOpaque,
    required this.borderSubtle,
    required this.borderSelected,
    required this.borderInput,
    required this.borderInputHover,
    required this.fieldFill,
    required this.fieldFillHover,
    required this.fieldFillDisabled,
    required this.focusRing,
    required this.positive,
    required this.positiveSubtle,
    required this.warning,
    required this.warningSubtle,
    required this.negative,
    required this.negativeSubtle,
    required this.info,
    required this.infoSubtle,
    required this.whatsapp,
    required this.contentOnWhatsapp,
    required this.bitcoin,
    required this.contentOnBitcoin,
    required this.mapGround,
    required this.mapWater,
    required this.mapPark,
    required this.mapStreet,
    required this.mapStreetMajor,
    required this.mapBorderLine,
    required this.mapLabel,
  });

  /// `background-primary`: the page ground.
  final Color backgroundPrimary;

  /// `background-secondary`: cards, sheets, raised surfaces and section bands.
  final Color backgroundSecondary;

  /// `background-tertiary`: wells, skeletons, hover fills and visited map pins.
  final Color backgroundTertiary;

  /// `background-inverse`: tooltips, toasts and other surfaces that flip the theme.
  final Color backgroundInverse;

  /// `background-overlay`: the translucent scrim behind dialogs, sheets and the lightbox.
  final Color backgroundOverlay;

  /// `background-on-photo`: the translucent ink pill for counters and controls over photos.
  final Color backgroundOnPhoto;

  /// `content-on-photo`: text and icons on [backgroundOnPhoto].
  final Color contentOnPhoto;

  /// `content-primary`: body text, headings and primary icons.
  final Color contentPrimary;

  /// `content-secondary`: supporting text, captions and secondary icons.
  final Color contentSecondary;

  /// `content-tertiary`: the quietest text that still reads at 4.5:1 (timestamps, footnotes).
  final Color contentTertiary;

  /// `content-placeholder`: placeholder text in fields (still 4.5:1; it is text).
  final Color contentPlaceholder;

  /// `content-inverse`: text on [backgroundInverse].
  final Color contentInverse;

  /// `content-disabled`: text and icons of disabled controls (exempt from contrast minimums).
  final Color contentDisabled;

  /// `accent`: the ink action fill. Near-black in light, near-white in dark.
  final Color accent;

  /// `accent-hover`: [accent] while hovered or pressed.
  final Color accentHover;

  /// `accent-subtle`: translucent ink for selected rows, range fills and pressed tertiary buttons.
  final Color accentSubtle;

  /// `content-on-accent`: labels and icons on [accent].
  final Color contentOnAccent;

  /// `signature`: the brass fill reserved for the few signature actions (book, pay, active save).
  final Color signature;

  /// `signature-hover`: [signature] while hovered or pressed (lighter, so labels keep contrast).
  final Color signatureHover;

  /// `signature-subtle`: translucent brass for selected signature states and highlights.
  final Color signatureSubtle;

  /// `content-on-signature`: labels and icons on [signature] (ink in both themes).
  final Color contentOnSignature;

  /// `brand`: tower-glass slate as a fill (brand bands, info solids, the light focus ring).
  final Color brand;

  /// `brand-subtle`: a faint slate wash for brand callouts.
  final Color brandSubtle;

  /// `content-brand`: slate text and icons that keep 4.5:1 on the grounds.
  final Color contentBrand;

  /// `brass`: fine details only: hairlines, eyebrow rules, rating stars, the map border line.
  /// In light it is about 4:1 on white, so never use it for text below 18px.
  final Color brass;

  /// `border-opaque`: dividers and card edges.
  final Color borderOpaque;

  /// `border-subtle`: the quietest separators inside a surface.
  final Color borderSubtle;

  /// `border-selected`: the edge of a selected card, chip or option.
  final Color borderSelected;

  /// `border-input`: the resting edge of fields and unchecked controls (3:1).
  final Color borderInput;

  /// `border-input-hover`: [borderInput] under the pointer.
  final Color borderInputHover;

  /// `field-fill`: the fill of text fields, selects and steppers.
  final Color fieldFill;

  /// `field-fill-hover`: [fieldFill] under the pointer.
  final Color fieldFillHover;

  /// `field-fill-disabled`: the fill of disabled fields.
  final Color fieldFillDisabled;

  /// `focus-ring`: the 2px keyboard focus outline. Slate in light, brass in dark.
  final Color focusRing;

  /// `positive`: success text, icons and solids.
  final Color positive;

  /// `positive-subtle`: success banner and pill fill.
  final Color positiveSubtle;

  /// `warning`: caution text, icons and solids (slow border lanes, expiring holds).
  final Color warning;

  /// `warning-subtle`: caution banner and pill fill.
  final Color warningSubtle;

  /// `negative`: error text, icons and destructive fills.
  final Color negative;

  /// `negative-subtle`: error banner and pill fill.
  final Color negativeSubtle;

  /// `info`: informational text, icons and solids.
  final Color info;

  /// `info-subtle`: informational banner and pill fill.
  final Color infoSubtle;

  /// `whatsapp`: fill behind the WhatsApp glyph on contact actions.
  final Color whatsapp;

  /// `content-on-whatsapp`: label and glyph on [whatsapp].
  final Color contentOnWhatsapp;

  /// `bitcoin`: fill behind the Bitcoin glyph on payment actions.
  final Color bitcoin;

  /// `content-on-bitcoin`: label and glyph on [bitcoin].
  final Color contentOnBitcoin;

  /// `map-ground`: land on the drawn map.
  final Color mapGround;

  /// `map-water`: the Pacific, rivers and reservoirs.
  final Color mapWater;

  /// `map-park`: parks and green areas.
  final Color mapPark;

  /// `map-street`: local streets.
  final Color mapStreet;

  /// `map-street-major`: boulevards and highways.
  final Color mapStreetMajor;

  /// `map-border-line`: the US–Mexico border line; draw it dashed so it never reads as a street.
  final Color mapBorderLine;

  /// `map-label`: place names on the map (4.5:1 on [mapGround]).
  final Color mapLabel;

  /// The light theme: paper grounds with a faint slate cast, ink text and actions.
  static const CbColors light = CbColors(
    backgroundPrimary: CbPalette.white,
    backgroundSecondary: Color(0xFFF4F6F9),
    backgroundTertiary: Color(0xFFE8ECF1),
    backgroundInverse: CbPalette.ink,
    backgroundOverlay: Color(0x8F000000),
    backgroundOnPhoto: Color(0xB80A0D12),
    contentOnPhoto: CbPalette.white,
    contentPrimary: CbPalette.ink,
    contentSecondary: Color(0xFF4A5361),
    contentTertiary: Color(0xFF5F6876),
    contentPlaceholder: Color(0xFF5F6876),
    contentInverse: CbPalette.white,
    contentDisabled: Color(0xFF9AA2AD),
    accent: CbPalette.ink,
    accentHover: Color(0xFF2B313A),
    accentSubtle: Color(0x140A0D12),
    contentOnAccent: CbPalette.white,
    signature: CbPalette.brassOnLight,
    signatureHover: Color(0xFFAE8C4B),
    signatureSubtle: Color(0x1F9C7A3A),
    contentOnSignature: CbPalette.black,
    brand: CbPalette.slate,
    brandSubtle: Color(0xFFE6EEF7),
    contentBrand: CbPalette.slate,
    brass: CbPalette.brassOnLight,
    borderOpaque: Color(0xFFDCE1E8),
    borderSubtle: Color(0xFFECEFF3),
    borderSelected: CbPalette.ink,
    borderInput: Color(0xFF7D8694),
    borderInputHover: Color(0xFF4A5361),
    fieldFill: CbPalette.white,
    fieldFillHover: Color(0xFFF4F6F9),
    fieldFillDisabled: Color(0xFFECEFF3),
    focusRing: CbPalette.slate,
    positive: Color(0xFF0B7A45),
    positiveSubtle: Color(0xFFE3F3EA),
    warning: Color(0xFF8A5700),
    warningSubtle: Color(0xFFFBF0D9),
    negative: Color(0xFFC0261B),
    negativeSubtle: Color(0xFFFDECEA),
    info: CbPalette.slate,
    infoSubtle: Color(0xFFE6EEF7),
    whatsapp: CbPalette.whatsappGreen,
    contentOnWhatsapp: CbPalette.black,
    bitcoin: CbPalette.bitcoinOrange,
    contentOnBitcoin: CbPalette.black,
    mapGround: Color(0xFFEEF1F4),
    mapWater: Color(0xFFC6DAEC),
    mapPark: Color(0xFFDCEBDC),
    mapStreet: CbPalette.white,
    mapStreetMajor: Color(0xFFF3E3BD),
    mapBorderLine: CbPalette.brassOnLight,
    mapLabel: Color(0xFF4A5361),
  );

  /// The dark theme: ink grounds, paper text and actions, brass focus ring.
  static const CbColors dark = CbColors(
    backgroundPrimary: CbPalette.ink,
    backgroundSecondary: Color(0xFF131922),
    backgroundTertiary: Color(0xFF1E2630),
    backgroundInverse: CbPalette.paper,
    backgroundOverlay: Color(0xB3000000),
    backgroundOnPhoto: Color(0xB80A0D12),
    contentOnPhoto: CbPalette.white,
    contentPrimary: CbPalette.paper,
    contentSecondary: Color(0xFFB4BDC8),
    contentTertiary: Color(0xFF8D97A3),
    contentPlaceholder: Color(0xFF8D97A3),
    contentInverse: CbPalette.ink,
    contentDisabled: Color(0xFF5B6470),
    accent: CbPalette.paper,
    accentHover: Color(0xFFD5DBE2),
    accentSubtle: Color(0x24F4F6F9),
    contentOnAccent: CbPalette.ink,
    signature: CbPalette.brassOnDark,
    signatureHover: Color(0xFFE3C792),
    signatureSubtle: Color(0x29D6B675),
    contentOnSignature: CbPalette.black,
    brand: CbPalette.slate,
    brandSubtle: Color(0xFF15283D),
    contentBrand: CbPalette.slateLight,
    brass: CbPalette.brassOnDark,
    borderOpaque: Color(0xFF2A3442),
    borderSubtle: Color(0xFF1E2630),
    borderSelected: CbPalette.paper,
    borderInput: Color(0xFF6E7988),
    borderInputHover: Color(0xFFA3ADB9),
    fieldFill: Color(0xFF131922),
    fieldFillHover: Color(0xFF1E2630),
    fieldFillDisabled: Color(0xFF0F141B),
    focusRing: CbPalette.brassOnDark,
    positive: Color(0xFF4CC38A),
    positiveSubtle: Color(0xFF10301F),
    warning: Color(0xFFF0B44A),
    warningSubtle: Color(0xFF3A2A0C),
    negative: Color(0xFFFF8A7E),
    negativeSubtle: Color(0xFF3D1714),
    info: CbPalette.slateLight,
    infoSubtle: Color(0xFF15283D),
    whatsapp: CbPalette.whatsappGreen,
    contentOnWhatsapp: CbPalette.black,
    bitcoin: CbPalette.bitcoinOrange,
    contentOnBitcoin: CbPalette.black,
    mapGround: Color(0xFF10161E),
    mapWater: Color(0xFF0E2438),
    mapPark: Color(0xFF13261A),
    mapStreet: Color(0xFF1E2733),
    mapStreetMajor: Color(0xFF3B3322),
    mapBorderLine: CbPalette.brassOnDark,
    mapLabel: Color(0xFFB4BDC8),
  );

  /// Every role in declaration order; used by [lerp] and the contrast tests.
  List<Color> get values => [
        backgroundPrimary, backgroundSecondary, backgroundTertiary, backgroundInverse, backgroundOverlay,
        backgroundOnPhoto, contentOnPhoto, contentPrimary, contentSecondary, contentTertiary,
        contentPlaceholder, contentInverse, contentDisabled, accent, accentHover, accentSubtle,
        contentOnAccent, signature, signatureHover, signatureSubtle, contentOnSignature, brand,
        brandSubtle, contentBrand, brass, borderOpaque, borderSubtle, borderSelected, borderInput,
        borderInputHover, fieldFill, fieldFillHover, fieldFillDisabled, focusRing, positive,
        positiveSubtle, warning, warningSubtle, negative, negativeSubtle, info, infoSubtle, whatsapp,
        contentOnWhatsapp, bitcoin, contentOnBitcoin, mapGround, mapWater, mapPark, mapStreet,
        mapStreetMajor, mapBorderLine, mapLabel,
      ];

  static CbColors _fromValues(List<Color> v) => CbColors(
        backgroundPrimary: v[0], backgroundSecondary: v[1], backgroundTertiary: v[2],
        backgroundInverse: v[3], backgroundOverlay: v[4], backgroundOnPhoto: v[5], contentOnPhoto: v[6],
        contentPrimary: v[7], contentSecondary: v[8], contentTertiary: v[9], contentPlaceholder: v[10],
        contentInverse: v[11], contentDisabled: v[12], accent: v[13], accentHover: v[14],
        accentSubtle: v[15], contentOnAccent: v[16], signature: v[17], signatureHover: v[18],
        signatureSubtle: v[19], contentOnSignature: v[20], brand: v[21], brandSubtle: v[22],
        contentBrand: v[23], brass: v[24], borderOpaque: v[25], borderSubtle: v[26],
        borderSelected: v[27], borderInput: v[28], borderInputHover: v[29], fieldFill: v[30],
        fieldFillHover: v[31], fieldFillDisabled: v[32], focusRing: v[33], positive: v[34],
        positiveSubtle: v[35], warning: v[36], warningSubtle: v[37], negative: v[38],
        negativeSubtle: v[39], info: v[40], infoSubtle: v[41], whatsapp: v[42],
        contentOnWhatsapp: v[43], bitcoin: v[44], contentOnBitcoin: v[45], mapGround: v[46],
        mapWater: v[47], mapPark: v[48], mapStreet: v[49], mapStreetMajor: v[50], mapBorderLine: v[51],
        mapLabel: v[52],
      );

  /// Interpolates every role from [a] to [b]; drives the animated theme switch.
  static CbColors lerp(CbColors a, CbColors b, double t) {
    if (identical(a, b) || t == 0) return a;
    if (t == 1) return b;
    final va = a.values, vb = b.values;
    return _fromValues([for (var i = 0; i < va.length; i++) Color.lerp(va[i], vb[i], t)!]);
  }

  /// A copy with the given roles replaced, e.g. a server-tuned brand or a test palette.
  CbColors copyWith({
    Color? backgroundPrimary,
    Color? backgroundSecondary,
    Color? backgroundTertiary,
    Color? backgroundInverse,
    Color? backgroundOverlay,
    Color? backgroundOnPhoto,
    Color? contentOnPhoto,
    Color? contentPrimary,
    Color? contentSecondary,
    Color? contentTertiary,
    Color? contentPlaceholder,
    Color? contentInverse,
    Color? contentDisabled,
    Color? accent,
    Color? accentHover,
    Color? accentSubtle,
    Color? contentOnAccent,
    Color? signature,
    Color? signatureHover,
    Color? signatureSubtle,
    Color? contentOnSignature,
    Color? brand,
    Color? brandSubtle,
    Color? contentBrand,
    Color? brass,
    Color? borderOpaque,
    Color? borderSubtle,
    Color? borderSelected,
    Color? borderInput,
    Color? borderInputHover,
    Color? fieldFill,
    Color? fieldFillHover,
    Color? fieldFillDisabled,
    Color? focusRing,
    Color? positive,
    Color? positiveSubtle,
    Color? warning,
    Color? warningSubtle,
    Color? negative,
    Color? negativeSubtle,
    Color? info,
    Color? infoSubtle,
    Color? whatsapp,
    Color? contentOnWhatsapp,
    Color? bitcoin,
    Color? contentOnBitcoin,
    Color? mapGround,
    Color? mapWater,
    Color? mapPark,
    Color? mapStreet,
    Color? mapStreetMajor,
    Color? mapBorderLine,
    Color? mapLabel,
  }) =>
      CbColors(
        backgroundPrimary: backgroundPrimary ?? this.backgroundPrimary,
        backgroundSecondary: backgroundSecondary ?? this.backgroundSecondary,
        backgroundTertiary: backgroundTertiary ?? this.backgroundTertiary,
        backgroundInverse: backgroundInverse ?? this.backgroundInverse,
        backgroundOverlay: backgroundOverlay ?? this.backgroundOverlay,
        backgroundOnPhoto: backgroundOnPhoto ?? this.backgroundOnPhoto,
        contentOnPhoto: contentOnPhoto ?? this.contentOnPhoto,
        contentPrimary: contentPrimary ?? this.contentPrimary,
        contentSecondary: contentSecondary ?? this.contentSecondary,
        contentTertiary: contentTertiary ?? this.contentTertiary,
        contentPlaceholder: contentPlaceholder ?? this.contentPlaceholder,
        contentInverse: contentInverse ?? this.contentInverse,
        contentDisabled: contentDisabled ?? this.contentDisabled,
        accent: accent ?? this.accent,
        accentHover: accentHover ?? this.accentHover,
        accentSubtle: accentSubtle ?? this.accentSubtle,
        contentOnAccent: contentOnAccent ?? this.contentOnAccent,
        signature: signature ?? this.signature,
        signatureHover: signatureHover ?? this.signatureHover,
        signatureSubtle: signatureSubtle ?? this.signatureSubtle,
        contentOnSignature: contentOnSignature ?? this.contentOnSignature,
        brand: brand ?? this.brand,
        brandSubtle: brandSubtle ?? this.brandSubtle,
        contentBrand: contentBrand ?? this.contentBrand,
        brass: brass ?? this.brass,
        borderOpaque: borderOpaque ?? this.borderOpaque,
        borderSubtle: borderSubtle ?? this.borderSubtle,
        borderSelected: borderSelected ?? this.borderSelected,
        borderInput: borderInput ?? this.borderInput,
        borderInputHover: borderInputHover ?? this.borderInputHover,
        fieldFill: fieldFill ?? this.fieldFill,
        fieldFillHover: fieldFillHover ?? this.fieldFillHover,
        fieldFillDisabled: fieldFillDisabled ?? this.fieldFillDisabled,
        focusRing: focusRing ?? this.focusRing,
        positive: positive ?? this.positive,
        positiveSubtle: positiveSubtle ?? this.positiveSubtle,
        warning: warning ?? this.warning,
        warningSubtle: warningSubtle ?? this.warningSubtle,
        negative: negative ?? this.negative,
        negativeSubtle: negativeSubtle ?? this.negativeSubtle,
        info: info ?? this.info,
        infoSubtle: infoSubtle ?? this.infoSubtle,
        whatsapp: whatsapp ?? this.whatsapp,
        contentOnWhatsapp: contentOnWhatsapp ?? this.contentOnWhatsapp,
        bitcoin: bitcoin ?? this.bitcoin,
        contentOnBitcoin: contentOnBitcoin ?? this.contentOnBitcoin,
        mapGround: mapGround ?? this.mapGround,
        mapWater: mapWater ?? this.mapWater,
        mapPark: mapPark ?? this.mapPark,
        mapStreet: mapStreet ?? this.mapStreet,
        mapStreetMajor: mapStreetMajor ?? this.mapStreetMajor,
        mapBorderLine: mapBorderLine ?? this.mapBorderLine,
        mapLabel: mapLabel ?? this.mapLabel,
      );

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! CbColors) return false;
    final a = values, b = other.values;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(values);
}

/// Elevation shadows. Read the active set with `context.cbShadows`.
@immutable
class CbShadows {
  /// Creates a shadow set.
  const CbShadows({required this.s100, required this.s200, required this.s300});

  /// `shadow-100`: resting cards that sit on a ground of the same color.
  final List<BoxShadow> s100;

  /// `shadow-200`: raised map pins, popovers, menus, hovered cards and the sticky booking bar.
  final List<BoxShadow> s200;

  /// `shadow-300`: sheets and dialogs over the scrim.
  final List<BoxShadow> s300;

  /// Light-theme shadows: soft and low.
  static const CbShadows light = CbShadows(
    s100: [
      BoxShadow(color: Color(0x14000000), offset: Offset(0, 1), blurRadius: 3),
      BoxShadow(color: Color(0x0A000000), offset: Offset(0, 1), blurRadius: 2),
    ],
    s200: [BoxShadow(color: Color(0x1F000000), offset: Offset(0, 4), blurRadius: 12)],
    s300: [BoxShadow(color: Color(0x29000000), offset: Offset(0, 12), blurRadius: 32)],
  );

  /// Dark-theme shadows: deeper, because ink grounds swallow soft ones.
  static const CbShadows dark = CbShadows(
    s100: [BoxShadow(color: Color(0x66000000), offset: Offset(0, 1), blurRadius: 3)],
    s200: [BoxShadow(color: Color(0x80000000), offset: Offset(0, 4), blurRadius: 14)],
    s300: [BoxShadow(color: Color(0x99000000), offset: Offset(0, 16), blurRadius: 40)],
  );
}

/// Spacing scale on a 4px grid (`space-100` = 4px). Use for padding, gaps and offsets.
abstract final class CbSpace {
  /// `space-0`: 2px, hairline gaps (badge offsets, icon nudges).
  static const double s0 = 2;

  /// `space-100`: 4px.
  static const double s100 = 4;

  /// `space-200`: 8px, gaps between an icon and its label.
  static const double s200 = 8;

  /// `space-300`: 12px, gaps inside compact controls.
  static const double s300 = 12;

  /// `space-400`: 16px, the default inner padding and the phone page gutter.
  static const double s400 = 16;

  /// `space-500`: 20px.
  static const double s500 = 20;

  /// `space-600`: 24px, card padding on wide screens and gaps between groups.
  static const double s600 = 24;

  /// `space-800`: 32px, gaps between sections on phones.
  static const double s800 = 32;

  /// `space-1000`: 40px.
  static const double s1000 = 40;

  /// `space-1200`: 48px, gaps between sections on wide screens.
  static const double s1200 = 48;

  /// `space-1600`: 64px, hero and page-level breathing room.
  static const double s1600 = 64;
}

/// Corner radii.
abstract final class CbRadius {
  /// `radius-100`: 4px, checkboxes and small tags.
  static const double r100 = 4;

  /// `radius-200`: 8px, fields, menus and photo thumbnails.
  static const double r200 = 8;

  /// `radius-300`: 12px, cards and listing photos.
  static const double r300 = 12;

  /// `radius-400`: 16px, dialogs and the booking panel.
  static const double r400 = 16;

  /// `radius-500`: 24px, the top corners of bottom sheets.
  static const double r500 = 24;

  /// `radius-pill`: fully rounded buttons, chips, pins and badges.
  static const double pill = 999;
}

/// Stroke widths.
abstract final class CbStroke {
  /// `stroke-hairline`: 1px dividers and resting edges.
  static const double hairline = 1;

  /// `stroke-thick`: 2px selected, focused-field and error edges.
  static const double thick = 2;

  /// `stroke-focus-ring`: the 2px keyboard focus outline.
  static const double focusRing = 2;

  /// `stroke-focus-offset`: the 2px gap between a control and its focus ring.
  static const double focusOffset = 2;
}

/// Fixed sizes for hit areas, icons and control heights.
abstract final class CbSize {
  /// `size-touch-target`: the minimum hit area of anything interactive (WCAG 2.5.8, platform 44).
  static const double touchTarget = 44;

  /// `size-icon-small`: 16px icons inside badges and dense meta rows.
  static const double iconSmall = 16;

  /// `size-icon-medium`: 20px icons in dense rows, fields and small buttons.
  static const double iconMedium = 20;

  /// `size-icon-large`: 24px icons everywhere else.
  static const double iconLarge = 24;

  /// `size-control-xsmall`: 32px visual height for inline controls (a field's clear button).
  /// The hit area still grows to [touchTarget].
  static const double controlXsmall = 32;

  /// `size-control-small`: 36px visual height for dense rows and cards; hit area 44.
  static const double controlSmall = 36;

  /// `size-control-medium`: 48px, the default height of buttons and fields side by side.
  static const double controlMedium = 48;

  /// `size-control-large`: 56px, docked calls to action and large fields.
  static const double controlLarge = 56;
}

/// Stacking order for overlays. Higher paints above lower.
abstract final class CbZ {
  /// The map canvas.
  static const int map = 0;

  /// Price and cluster pins.
  static const int mapPin = 10;

  /// The preview card of the selected pin.
  static const int mapCard = 20;

  /// Sticky headers and the booking bar.
  static const int sticky = 30;

  /// Site header and bottom navigation.
  static const int nav = 40;

  /// Bottom and side sheets.
  static const int sheet = 50;

  /// Dialogs and the lightbox.
  static const int modal = 60;

  /// Toasts.
  static const int toast = 70;

  /// Tooltips and popovers.
  static const int tooltip = 80;
}

/// Window-width breakpoints (logical px). See `context.cbWindow`.
abstract final class CbBreakpoint {
  /// From here up: tablet layouts, two-column lists, the side sheet replaces the bottom sheet.
  static const double medium = 600;

  /// From here up: desktop layouts, list beside the map, the sticky booking aside.
  static const double expanded = 1024;

  /// From here up: wide desktop; content stops growing at [contentMax].
  static const double wide = 1440;

  /// The widest a page's content column grows.
  static const double contentMax = 1200;
}

/// Opacity values.
abstract final class CbOpacity {
  /// Disabled controls that cannot use a dedicated disabled role (photos, custom art).
  static const double disabled = 0.4;

  /// The scrim strength baked into `background-overlay` in light; for custom barriers.
  static const double scrim = 0.56;
}

/// Motion durations. Always pass them through `context.cbDuration(...)`, which returns zero when
/// the user asked the system to reduce motion.
abstract final class CbDuration {
  /// `duration-instant`: 100ms, hover and press fills, check marks.
  static const Duration instant = Duration(milliseconds: 100);

  /// `duration-fast`: 150ms, focus rings, chips, small toggles, tooltips.
  static const Duration fast = Duration(milliseconds: 150);

  /// `duration-moderate`: 250ms, expanding rows, calendar range fills, card lifts.
  static const Duration moderate = Duration(milliseconds: 250);

  /// `duration-sheet`: 300ms, sheets, dialogs and the lightbox entering.
  static const Duration sheet = Duration(milliseconds: 300);

  /// `duration-slow`: 400ms, page-level changes and the theme switch.
  static const Duration slow = Duration(milliseconds: 400);

  /// `duration-number`: 400ms, counting prices and totals between values.
  static const Duration number = Duration(milliseconds: 400);

  /// `duration-shimmer`: 1200ms, one skeleton shimmer sweep.
  static const Duration shimmer = Duration(milliseconds: 1200);

  /// `duration-pulse`: 1600ms, one live-indicator pulse (online dot, live border wait).
  static const Duration pulse = Duration(milliseconds: 1600);

  /// `duration-stagger`: 30ms between items entering in sequence.
  static const Duration stagger = Duration(milliseconds: 30);

  /// `duration-toast-hold`: 4s a toast stays readable. A hold time, not motion: do not zero it.
  static const Duration toastHold = Duration(seconds: 4);
}

/// Motion curves.
abstract final class CbEasing {
  /// `easing-standard`: most state changes.
  static const Curve standard = Cubic(0.2, 0, 0, 1);

  /// `easing-enter`: elements arriving (decelerate).
  static const Curve enter = Cubic(0, 0, 0.2, 1);

  /// `easing-exit`: elements leaving (accelerate).
  static const Curve exit = Cubic(0.4, 0, 1, 1);

  /// `easing-sheet`: sheets and the lightbox, a soft settle without bounce.
  static const Curve sheet = Cubic(0.32, 0.72, 0, 1);

  /// `easing-emphasized`: the few moments that deserve a beat (booking confirmed, saved).
  static const Curve emphasized = Cubic(0.3, 0, 0, 1.15);

  /// `easing-linear`: progress, shimmer and pulse loops.
  static const Curve linear = Curves.linear;
}

/// Type styles: family, size, leading, weight and tracking. Colors come from `context.cb`; apply
/// them with `.copyWith(color: ...)`. Leading is generous so Spanish diacritics never clip.
abstract final class CbType {
  /// The package that bundles the fonts.
  static const String package = 'crossborder_design';

  /// `display-large`: one hero title per desktop page. Inter Tight.
  static const TextStyle displayLarge = TextStyle(
    fontFamily: 'InterTight',
    package: package,
    fontSize: 52,
    height: 1.1,
    fontWeight: FontWeight.w600,
    fontVariations: [FontVariation('wght', 600)],
    letterSpacing: -1.04,
  );

  /// `display-medium`: phone hero titles and confirmation headlines.
  static const TextStyle displayMedium = TextStyle(
    fontFamily: 'InterTight',
    package: package,
    fontSize: 44,
    height: 1.12,
    fontWeight: FontWeight.w600,
    fontVariations: [FontVariation('wght', 600)],
    letterSpacing: -0.88,
  );

  /// `display-small`: section heroes (the building page, the border guide).
  static const TextStyle displaySmall = TextStyle(
    fontFamily: 'InterTight',
    package: package,
    fontSize: 36,
    height: 1.16,
    fontWeight: FontWeight.w600,
    fontVariations: [FontVariation('wght', 600)],
    letterSpacing: -0.54,
  );

  /// `heading-xlarge`: the listing title.
  static const TextStyle headingXlarge = TextStyle(
    fontFamily: 'InterTight',
    package: package,
    fontSize: 30,
    height: 1.2,
    fontWeight: FontWeight.w600,
    fontVariations: [FontVariation('wght', 600)],
    letterSpacing: -0.3,
  );

  /// `heading-large`: page section titles.
  static const TextStyle headingLarge = TextStyle(
    fontFamily: 'InterTight',
    package: package,
    fontSize: 24,
    height: 1.25,
    fontWeight: FontWeight.w600,
    fontVariations: [FontVariation('wght', 600)],
    letterSpacing: -0.12,
  );

  /// `heading-medium`: sheet and dialog titles, card group titles.
  static const TextStyle headingMedium = TextStyle(
    fontFamily: 'InterTight',
    package: package,
    fontSize: 20,
    height: 1.3,
    fontWeight: FontWeight.w600,
    fontVariations: [FontVariation('wght', 600)],
  );

  /// `heading-small`: card titles and list section headers.
  static const TextStyle headingSmall = TextStyle(
    fontFamily: 'InterTight',
    package: package,
    fontSize: 17,
    height: 1.35,
    fontWeight: FontWeight.w600,
    fontVariations: [FontVariation('wght', 600)],
  );

  /// `label-large`: large and medium button labels, emphasized values.
  static const TextStyle labelLarge = TextStyle(
    fontFamily: 'Inter',
    package: package,
    fontSize: 16,
    height: 1.25,
    fontWeight: FontWeight.w600,
    fontVariations: [FontVariation('wght', 600)],
  );

  /// `label-medium`: small buttons, chips, tabs and field labels.
  static const TextStyle labelMedium = TextStyle(
    fontFamily: 'Inter',
    package: package,
    fontSize: 14,
    height: 1.3,
    fontWeight: FontWeight.w600,
    fontVariations: [FontVariation('wght', 600)],
  );

  /// `label-small`: badges, pins and dense meta labels.
  static const TextStyle labelSmall = TextStyle(
    fontFamily: 'Inter',
    package: package,
    fontSize: 12,
    height: 1.34,
    fontWeight: FontWeight.w600,
    fontVariations: [FontVariation('wght', 600)],
  );

  /// `label-caps`: eyebrows and overlines. Upper-case the text yourself (see `CbCaption`).
  static const TextStyle labelCaps = TextStyle(
    fontFamily: 'Inter',
    package: package,
    fontSize: 12,
    height: 1.34,
    fontWeight: FontWeight.w600,
    fontVariations: [FontVariation('wght', 600)],
    letterSpacing: 0.96,
  );

  /// `paragraph-large`: lead paragraphs and hero subtitles.
  static const TextStyle paragraphLarge = TextStyle(
    fontFamily: 'Inter',
    package: package,
    fontSize: 18,
    height: 1.55,
    fontWeight: FontWeight.w400,
    fontVariations: [FontVariation('wght', 400)],
  );

  /// `paragraph-medium`: body text and chat messages.
  static const TextStyle paragraphMedium = TextStyle(
    fontFamily: 'Inter',
    package: package,
    fontSize: 16,
    height: 1.5,
    fontWeight: FontWeight.w400,
    fontVariations: [FontVariation('wght', 400)],
  );

  /// `paragraph-small`: supporting text, helper lines and card meta.
  static const TextStyle paragraphSmall = TextStyle(
    fontFamily: 'Inter',
    package: package,
    fontSize: 14,
    height: 1.45,
    fontWeight: FontWeight.w400,
    fontVariations: [FontVariation('wght', 400)],
  );

  /// `paragraph-xsmall`: footnotes, legal lines and timestamps.
  static const TextStyle paragraphXsmall = TextStyle(
    fontFamily: 'Inter',
    package: package,
    fontSize: 12,
    height: 1.4,
    fontWeight: FontWeight.w400,
    fontVariations: [FontVariation('wght', 400)],
  );

  /// `price-large`: the listing price and booking totals. Tabular figures.
  static const TextStyle priceLarge = TextStyle(
    fontFamily: 'InterTight',
    package: package,
    fontSize: 28,
    height: 1.2,
    fontWeight: FontWeight.w600,
    fontVariations: [FontVariation('wght', 600)],
    fontFeatures: [FontFeature.tabularFigures()],
    letterSpacing: -0.28,
  );

  /// `price-medium`: card prices and breakdown totals. Tabular figures.
  static const TextStyle priceMedium = TextStyle(
    fontFamily: 'InterTight',
    package: package,
    fontSize: 18,
    height: 1.3,
    fontWeight: FontWeight.w600,
    fontVariations: [FontVariation('wght', 600)],
    fontFeatures: [FontFeature.tabularFigures()],
  );

  /// `price-small`: map pins and breakdown lines. Tabular figures.
  static const TextStyle priceSmall = TextStyle(
    fontFamily: 'InterTight',
    package: package,
    fontSize: 14,
    height: 1.3,
    fontWeight: FontWeight.w600,
    fontVariations: [FontVariation('wght', 600)],
    fontFeatures: [FontFeature.tabularFigures()],
  );

  /// `mono-medium`: Bitcoin addresses, booking codes and one-time codes. IBM Plex Mono.
  static const TextStyle monoMedium = TextStyle(
    fontFamily: 'IBMPlexMono',
    package: package,
    fontSize: 14,
    height: 1.45,
    fontWeight: FontWeight.w500,
  );

  /// `mono-small`: dense codes in admin tables.
  static const TextStyle monoSmall = TextStyle(
    fontFamily: 'IBMPlexMono',
    package: package,
    fontSize: 12,
    height: 1.4,
    fontWeight: FontWeight.w500,
  );

  /// [style] with tabular (fixed-width) figures, for numbers that tick or align in columns.
  static TextStyle tabular(TextStyle style) =>
      style.copyWith(fontFeatures: [...?style.fontFeatures, const FontFeature.tabularFigures()]);
}
