# CrossBorder Living Flutter Design System

[![Flutter CI](https://github.com/shah77pc/crossborder-flutter-design/actions/workflows/flutter-ci.yml/badge.svg?branch=main)](https://github.com/shah77pc/crossborder-flutter-design/actions/workflows/flutter-ci.yml)

The challenge behind CrossBorder Living was to create a coherent Flutter component library for bilingual English and Spanish interfaces, with one design language across both. I combined color and typography tokens, light and dark themes, accessible keyboard and touch interaction helpers, locale-aware formatting utilities, and reusable components for CrossBorder Living screens.

## Foundations

| Area | Implementation |
| --- | --- |
| Theme and tokens | `lib/src/foundation/theme.dart` and `tokens.dart` define palette, type, spacing, motion, and theme extensions. |
| Locale and formatting | `locale.dart` and `format.dart` handle English and Spanish copy, dates, times, counts, and currency values. |
| Interaction | `interaction.dart` and `selection.dart` provide focus, keyboard, touch target, and selection behavior. |
| Typography | Bundled Inter, Inter Tight, and IBM Plex Mono fonts include their OFL license files. |

## Component families

| Family | Included examples |
| --- | --- |
| Action | Buttons, icon buttons, chips, links, toggles, and copy/share actions. |
| Input | Text and phone fields, selection controls, sliders, steppers, and segmented controls. |
| Surfaces | Cards, dialogs, sheets, popovers, tooltips, and list items. |
| Navigation | Navigation bars, page structure, and tabs. |
| Feedback | Banners, badges, progress, skeleton, toast, and empty states. |
| Messaging | Chat bubbles, composer, thread, launcher, and presence indicators. |
| Content and border | Prose plus border crossing time and traffic presentation components. |

The public API is exported from `lib/crossborder_design.dart`. Flutter is the runtime dependency. The package manifest sets `publish_to: none` for local or repository-based use.

## Use locally

Point a Flutter project's `pubspec.yaml` at a checkout of this package:

```yaml
dependencies:
  crossborder_design:
    path: ../crossborder-design-system
```

Then import `package:crossborder_design/crossborder_design.dart` into the Flutter application.

## Synthetic component gallery

I use the same components in a bilingual border-planning gallery, with English/light and Spanish/dark panels, responsive lane selection, a wait card, and forecast range bars. These captures are actual Flutter widget renders using fictional values, not live crossing information.

![Synthetic bilingual light and dark component gallery](docs/gallery/crossborder-gallery-desktop.png)

[Compact layout capture](docs/gallery/crossborder-gallery-compact.png)

Run the gallery's layout and interaction checks:

```sh
flutter test test/gallery/border_gallery_test.dart
```

To render the PNGs as part of the test, set `CB_CAPTURE_GALLERY=1` in your environment (for PowerShell, `$env:CB_CAPTURE_GALLERY = '1'`), then run the same command. Captures are written to `build/gallery-preview/`. For matching Material icons in a headless test, set `FLUTTER_ROOT` to your existing SDK folder.

The gallery and foundation suite passed 43 tests and targeted gallery analysis reported no issues in a local Flutter 3.47.9 / Dart 3.13.7 offline environment. The cached compatible dependency versions were `meta 1.18.3` and `vector_math 2.4.0` because the locally unavailable locked versions were 1.19.0 and 2.4.4 respectively. The repository lockfile is unchanged; the canonical dependency-lock test has not been repeated in this environment.

## Verification

`flutter analyze` reported no issues on the library. `flutter test` passed 41 foundation tests covering formatting, interaction, and tokens.

## Package contents

This package contains Flutter component source, foundation tests, and font assets. The bundled fonts have accompanying OFL license files in `fonts/`.
