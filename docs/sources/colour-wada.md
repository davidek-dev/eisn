# Colour palette from Sanzo Wada

Used in: `lib/core/design/tokens.dart` (`EisnColors`),
`lib/core/design/palette.dart` (`Palettes`) and
`lib/core/design/theme.dart`. Coral (combination 332) is the default
palette (EIS-55). The theme setting (EIS-50) offers seven palettes: coral,
spinel (277), laelia (337), benzol (281), sea (284), olympic (67) and
apricot (328). The orange the app shipped with before (`#ff4f1f`) is gone
from the app code.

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
| Coral Red | `#f58e84` | 0/55/40/0 | 332 | coral, dark accent |
| Scarlet | `#cb2f43` | 10/95/72/7 | 332 | coral, light accent |
| Deep Slate Olive | `#253122` | 76/60/80/62 | 332 | coral, companion |
| Dusky Green | `#004f46` | 100/30/64/50 | 332 | coral, companion |
| Sea Green | `#00b49b` | 80/0/51/0 | 284 | sea, dark accent |
| Dusky Green | `#004f46` | 100/30/64/50 | 284 | sea, light accent |
| Eugenia Red \| A | `#e2625e` | 7/76/60/0 | 284 | sea, companion |
| Apricot Yellow | `#ffdd00` | 0/10/100/0 | 284 | sea, companion |
| Olympic Blue | `#5a82b3` | 69/44/10/0 | 67 | olympic, dark accent |
| Dark Tyrian Blue | `#12354e` | 90/66/36/50 | 67 | olympic, light accent |
| Apricot Orange | `#f68c50` | 0/55/75/0 | 328 | apricot, dark accent |
| Brick Red | `#a84222` | 22/84/100/18 | 328 | apricot, light accent |
| Vandyke Brown | `#4b3317` | 56/71/97/52 | 328 | apricot, companion |
| Light Porcelain Green | `#00908a` | 86/22/50/3 | 328 | apricot, companion |

Combination 67 has only two colours, so olympic has no companions.
Names keep the dataset's spelling, such as "Antwarp" below.

## How the candidates were chosen (EIS-37)

Each candidate is one Wada combination that holds a lighter colour for
dark mode and a darker colour of the same hue family for light mode, so
both accents come from the same printed combination and neither hex is
adjusted. Combinations whose colours could not pass the criteria below
unchanged were skipped, not adjusted. The WCAG 2.x criteria, checked for
coral by `test/core/design/palette_test.dart` in both modes:

- accent on the scaffold background and surface: at least 4.5:1, so the
  accent can carry text, not only icons;
- accent icon on the glass navigation bar and on its lens: at least 3:1;
- the label colour on the accent (`onPrimary`): at least 4.5:1. Dark mode
  uses the dark background colour, light mode the light background
  colour.

Ratios (WCAG 2.x, glass and lens composited over the scaffold background
as in `navigation_glass_test.dart`):

| Candidate | Mode | Accent | background | surface | glass | lens | onPrimary |
| --- | --- | --- | --- | --- | --- | --- | --- |
| coral (332) | dark | Coral Red | 8.56 | 7.96 | 8.21 | 6.32 | 8.56 |
| coral (332) | light | Scarlet | 4.70 | 5.21 | 5.07 | 5.21 | 4.70 |
| sea (284) | dark | Sea Green | 7.54 | 7.01 | 7.23 | 5.57 | 7.54 |
| sea (284) | light | Dusky Green | 8.58 | 9.52 | 9.25 | 9.50 | 8.58 |
| olympic (67) | dark | Olympic Blue | 4.97 | 4.62 | 4.77 | 3.67 | 4.97 |
| olympic (67) | light | Dark Tyrian Blue | 11.50 | 12.77 | 12.41 | 12.75 | 11.50 |
| apricot (328) | dark | Apricot Orange | 8.28 | 7.70 | 7.94 | 6.11 | 8.28 |
| apricot (328) | light | Brick Red | 5.46 | 6.06 | 5.89 | 6.05 | 5.46 |
| former orange | dark | `#ff4f1f` | 6.02 | 5.60 | 5.78 | 4.45 | 6.02 |
| former orange | light | `#ff4f1f` | 2.96 | 3.29 | 3.19 | 3.28 | 6.02 |

The former orange fails 3:1 on the light background, which is why light
mode needs a darker accent.

## Considered and dropped

Earlier rounds also had these candidates. They passed the same criteria
and were removed after the owner looked at them on the phone:

| Candidate | Combination | Accents (dark / light) | Why dropped |
| --- | --- | --- | --- |
| ember | 285 | Peach Red `#f15a30` / Burnt Sienna `#ae5224` | left off the owner's shortlist after the second round |
| lagoon | 208 | Green Blue `#099197` / Antwarp Blue `#007190` | the owner did not like it in the mock |
| cameo | 120 | Cameo Pink `#e0b3b6` / Pompeian Red `#ab2439` | too close to coral, not needed |
| frost | 49 | Pale King's Blue `#a7d4e4` / Blue `#006eb8` | the owner did not like it |
| amber | 288 | Yellow Orange `#f99d1b` / Sepia `#644b1e` | not on the owner's favourite list |
| laelia | 337 | Laelia Pink `#ca92a8` / Violet Carmine `#713b4c` | its brown and violet were not distinct enough |
| benzol | 281 | Benzol Green `#00978d` / Antwarp Blue `#007190` | the owner dropped it after the third round |
| spinel | 277 | Spinel Red `#f27291` / Rosolanc Purple `#b73f74` | the owner dropped it after the third round |
| salvia | 139 | Salvia Blue `#97acc8` / Deep Indigo `#051230` | never shown: the light accent is almost black |

## Colour roles (secondary and tertiary)

The owner asked to see each candidate as a combination, not as a single
accent. Each candidate now has a secondary colour and, where the
combination allows, a tertiary colour, both from its own combination.

Rules, checked for coral by `test/core/design/palette_test.dart` and
summed up in `.claude/rules/ui.md`:

| Role | Used for | Minimum |
| --- | --- | --- |
| primary (accent) | actions, the active state, the one highlight of a screen, the run category | 4.5:1 on background and surface (may carry text); labels on it 4.5:1; 3:1 on the glass and the lens |
| secondary | a second category or data series, such as strength or walk breaks | 3:1 on background and surface (WCAG 1.4.11). Graphics only: bars, dots, strokes, icons. Never body text, never a fill with a label on it |
| tertiary | a third category or small markers, such as sleep or warm-up | same as secondary |

Colour is never the only cue: every category also carries a label or an
icon (WCAG 1.4.1). Near-black colours of a combination (Black) are not
used as roles, because they read as text.

Unlike the accents, role colours may be adjusted. A role colour is used
unchanged when it reaches 3:1 in a mode. When it does not, only its
OKLab lightness is moved, in steps of 0.005, until it reaches 3:1 on
both background and surface; hue and chroma stay, and chroma shrinks
only where sRGB cannot hold it. Hue drift stays under 4 degrees (HSL); the
largest is 3.3 degrees, coral's dark-mode green.

One exception, at the owner's request: coral's green at the 3:1 minimum
(`#2c6e64` in dark mode, the unchanged `#004f46` in light mode) looked
too dark on small elements, so it was lightened the same way to about
4.5:1 in dark mode and about 5:1 in light mode.

| Palette | Role | Wada colour | Source | Dark mode | Light mode |
| --- | --- | --- | --- | --- | --- |
| coral (332) | secondary | Dusky Green | `#004f46` | `#48897e` (L +0.200, 4.52:1) | `#307167` (L +0.120, 5.14:1) |
| coral (332) | tertiary | Deep Slate Olive | `#253122` | `#596756` (L +0.200) | unchanged |
| sea (284) | secondary | Eugenia Red \| A | `#e2625e` | unchanged | unchanged |
| sea (284) | tertiary | Apricot Yellow | `#ffdd00` | unchanged | `#9f8a08` (L -0.265) |
| olympic (67) | secondary | Dark Tyrian Blue (dark), Olympic Blue (light) | `#12354e`, `#5a82b3` | `#456884` (L +0.186) | unchanged |
| apricot (328) | secondary | Light Porcelain Green | `#00908a` | unchanged | unchanged |
| apricot (328) | tertiary | Vandyke Brown | `#4b3317` | `#795e42` (L +0.160) | unchanged |

Olympic has no tertiary: it is a two-colour combination, so its
secondary is the other blue of each mode.
The light-mode tertiaries of coral and apricot are very dark (Deep
Slate Olive, Vandyke Brown) and may read close to the text colour
(coral's `#253122` is 1.37:1 against the light foreground `#121214`), so
they must never be used where they could be read as text.

### Palettes added for the theme setting (EIS-50)

Spinel, laelia and benzol were dropped from the candidate list before
their role colours were written down, so the companions below were read
from the dataset (commit `c142bd0`) and adjusted with the rule above.
Near-black colours (Dull Violet Black `#1e0e3f`, Black `#111314`) are not
used.

| Palette | Role | Wada colour | Source | Dark mode | Light mode |
| --- | --- | --- | --- | --- | --- |
| spinel (277) | secondary | Olive | `#837e31` | unchanged | unchanged |
| laelia (337) | secondary | Vistoris Lake | `#6d4145` | `#845659` (L +0.075) | unchanged |
| benzol (281) | secondary | Cobalt Green | `#96d1aa` | unchanged | `#5f9873` (L -0.180) |
| benzol (281) | tertiary | Pale Lemon Yellow | `#ffefae` | unchanged | `#9b8c4e` (L -0.310) |

Palettes without a third usable colour (spinel, laelia, olympic) use the
neutral muted colour of the mode (`EisnColors.darkMuted`, `lightMuted`)
as tertiary. It reaches 4.5:1, is never the accent, and keeps the rule
that every colour other than the three roles is neutral. No hue is
invented.

All seven palettes pass the criteria above in both modes, checked by
`test/core/design/palette_test.dart`, which runs every palette.
