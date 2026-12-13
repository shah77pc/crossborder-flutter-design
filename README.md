# CrossBorder Living Flutter Design System

A Flutter component library for bilingual English and Spanish interfaces. It combines color and type tokens, light and dark themes, accessible interaction helpers, formatting utilities, and reusable components. The package keeps its product identity while exposing the visual and interaction pieces independently of the original application.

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

The public API is exported from `lib/crossborder_design.dart`. The package declares Flutter as its runtime dependency and has no third-party runtime packages. `publish_to: none` prevents accidental publication to pub.dev.

## Use locally

Point a Flutter project's `pubspec.yaml` at a checkout of this package:

```yaml
dependencies:
  crossborder_design:
    path: ../crossborder-design-system
```

Then import `package:crossborder_design/crossborder_design.dart`. The package is a library; it does not ship a standalone app runner.

## Verification

`flutter analyze` reported no issues on the curated library. `flutter test` passed 41 foundation tests covering formatting, interaction, and tokens. The repository contains a focused test set; it does not claim visual or behavior coverage for every component.

## Scope

This package contains reusable Flutter source and licensed font assets. The application, listing data, property photos, component gallery, generated build output, and golden image files are outside this library. There is no project-level license file; the included OFL files apply to the bundled fonts.
