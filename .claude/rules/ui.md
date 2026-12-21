---
paths:
  - "lib/core/design/**"
  - "lib/features/*/presentation/**"
  - "lib/app.dart"
---

# UI code

- Only design tokens from `lib/core/design/tokens.dart` and
  `lib/core/design/motion.dart`. No literal colors, font sizes, spacing,
  radii or durations in widgets.
- Every user-facing string goes into `lib/l10n/app_en.arb` with a
  description. Lowercase is intentional for section names and headings.
- Thin type with generous spacing. Three color roles, everything else
  neutral. Accent (`primary`), used sparingly: the wordmark dot, the
  active state, one highlight per screen; it may carry text.
- Secondary and tertiary are for graphics only: charts, progress,
  category markers. Never text, never a fill with a label on it.
- The only other colours are the three pain signal colours (`EisnSignal`),
  used by `EisnPainIndicator` and `EisnPainDot` only, the dot just next to
  a label that names the level in words, see
  `docs/design/signal-colours.md`.
- Toolbar titles are capped at `Sizes.toolbarTitleMaxScale` because the
  toolbar has a fixed height (Flutter's own AppBar clamps at 1.34 too). The
  full title is still spoken as a header; body content still scales to
  200 %.
- Dot-matrix type only for numbers and short accents, never for body text.
- Motion: short and purposeful. Use `Motion.fast` for feedback,
  `Motion.base` for state changes, `Motion.slow` only for page-level
  transitions. Respect `MediaQuery.disableAnimations`.
- Accessibility: tap targets at least 48 x 48, semantic labels for icons
  and custom painters, text scales without clipping up to 200 %.
- Prefer composition of small widgets over large `build` methods. Mark
  widgets `const` wherever possible.
- Add or update a widget test for every new screen.
- Import Material from `package:material_ui/material_ui.dart`, never
  `package:flutter/material.dart` (deprecated since Flutter 3.50).
