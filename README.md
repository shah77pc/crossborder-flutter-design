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

## Verification

`flutter analyze` reported no issues on the library. `flutter test` passed 41 foundation tests covering formatting, interaction, and tokens.

## Package contents

This package contains Flutter component source, foundation tests, and font assets. The bundled fonts have accompanying OFL license files in `fonts/`.
