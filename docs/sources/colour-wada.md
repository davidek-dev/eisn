# Accent colour candidates from Sanzo Wada

Used in: `lib/core/design/palette.dart` (EIS-37). The candidates are only
shown in the debug palette picker; release builds keep the current orange
until the owner picks one.

## Sources

- **The book.** Sanzo Wada (1883-1967), *A Dictionary of Color
  Combinations*, Seigensha Art Publishing, Kyoto, ISBN 978-4-86152-247-5.
  348 combinations of 2, 3 and 4 colours, built from 159 named colours.
  The book gives each colour as CMYK percentages.
  <https://en.seigensha.com/?p=17706>
- **The dataset we read the values from.** Matt DesLauriers,
  *dictionary-of-colour-combinations*, MIT licence, 2020, commit
  `c142bd0bc8049ea48db4da5eb397981f047e8ef4`.
  <https://github.com/mattdesl/dictionary-of-colour-combinations>
  It is a fork of Dain M. Blodorn Kim's data for
  <https://github.com/dblodorn/sanzo-wada>. Per its README the fork fixes
  some wrong entries of the original and converts the book's CMYK to RGB
  with a perceptual conversion. The hex values below are that conversion,
  not values printed in the book.

## Pantone

We found no citable source that maps Wada's colours to Pantone numbers.
The book specifies its colours in CMYK, and the dataset has no Pantone
field. This file therefore lists no Pantone numbers. Do not add any
without a source.

## Colours used

Hex and CMYK exactly as `colors.json` gives them. Combination numbers are
the book's numbers (1 to 348).

| Colour | Hex | CMYK (C/M/Y/K) | Combination | Role |
| --- | --- | --- | --- | --- |
| Peach Red | `#f15a30` | 0/80/90/0 | 285 | ember, dark accent |
| Burnt Sienna | `#ae5224` | 22/76/100/15 | 285 | ember, light accent |
| Turquoise Green | `#b5decc` | 29/0/24/0 | 285 | ember, companion |
| Light Brown Drab | `#b59392` | 8/30/20/25 | 285 | ember, companion |
| Green Blue | `#099197` | 82/24/40/3 | 208 | lagoon, dark accent |
| Antwarp Blue | `#007190` | 100/40/30/10 | 208 | lagoon, light accent |
| Sulpher Yellow | `#f5ecc2` | 4/4/28/0 | 208 | lagoon, companion |
| Coral Red | `#f58e84` | 0/55/40/0 | 332 | coral, dark accent |
| Scarlet | `#cb2f43` | 10/95/72/7 | 332 | coral, light accent |
| Deep Slate Olive | `#253122` | 76/60/80/62 | 332 | coral, companion |
| Dusky Green | `#004f46` | 100/30/64/50 | 332 | coral, companion |

Names keep the dataset's spelling ("Antwarp", "Sulpher").

## How the candidates were chosen

Each candidate is one Wada combination that holds a lighter colour for
dark mode and a darker colour of the same hue family for light mode, so
both accents come from the same printed combination and neither hex is
adjusted. The WCAG 2.x criteria, checked by
`test/core/design/palette_test.dart` in both modes:

- accent on the scaffold background: at least 4.5:1, so the accent can
  carry text, not only icons;
- accent icon on the glass navigation bar and on its lens: at least 3:1;
- the label colour on the accent (`onPrimary`): at least 4.5:1. Dark mode
  uses the dark background colour, light mode the light background
  colour.

Ratios (WCAG 2.x, glass and lens composited over the scaffold background
as in `navigation_glass_test.dart`):

| Candidate | Mode | Accent | background | surface | glass | lens | onPrimary |
| --- | --- | --- | --- | --- | --- | --- | --- |
| ember (285) | dark | Peach Red | 5.89 | 5.47 | 5.65 | 4.35 | 5.89 |
| ember (285) | light | Burnt Sienna | 4.69 | 5.21 | 5.06 | 5.20 | 4.69 |
| lagoon (208) | dark | Green Blue | 5.19 | 4.83 | 4.98 | 3.83 | 5.19 |
| lagoon (208) | light | Antwarp Blue | 5.03 | 5.58 | 5.42 | 5.57 | 5.03 |
| coral (332) | dark | Coral Red | 8.56 | 7.96 | 8.21 | 6.32 | 8.56 |
| coral (332) | light | Scarlet | 4.70 | 5.21 | 5.07 | 5.21 | 4.70 |
| current | dark | `#ff4f1f` | 6.02 | 5.60 | 5.78 | 4.45 | 6.02 |
| current | light | `#ff4f1f` | 2.96 | 3.29 | 3.19 | 3.28 | 6.02 |

The picker shows the same ratios, computed in the app. The current orange
fails 3:1 on the light background, which is why light mode needs a darker
accent.
