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
| Cameo Pink | `#e0b3b6` | 10/32/19/0 | 120 | cameo, dark accent |
| Pompeian Red | `#ab2439` | 18/97/74/19 | 120 | cameo, light accent |
| Spinel Red | `#f27291` | 0/70/21/0 | 277 | spinel, dark accent |
| Rosolanc Purple | `#b73f74` | 30/90/33/0 | 277 | spinel, light accent |
| Olive | `#837e31` | 48/38/100/15 | 277 | spinel, companion |
| Dull Violet Black | `#1e0e3f` | 95/106/38/50 | 277 | spinel, companion |
| Laelia Pink | `#ca92a8` | 20/48/18/0 | 337 | laelia, dark accent |
| Violet Carmine | `#713b4c` | 64/90/70/10 | 337 | laelia, light accent |
| Vistoris Lake | `#6d4145` | 40/71/55/40 | 337 | laelia, companion |
| Black | `#111314` | 20/10/15/100 | 337, 288 | laelia and amber, companion |
| Sea Green | `#00b49b` | 80/0/51/0 | 284 | sea, dark accent |
| Dusky Green | `#004f46` | 100/30/64/50 | 284 | sea, light accent |
| Eugenia Red \| A | `#e2625e` | 7/76/60/0 | 284 | sea, companion |
| Apricot Yellow | `#ffdd00` | 0/10/100/0 | 284 | sea, companion |
| Benzol Green | `#00978d` | 100/15/55/0 | 281 | benzol, dark accent |
| Antwarp Blue | `#007190` | 100/40/30/10 | 281 | benzol, light accent |
| Pale Lemon Yellow | `#ffefae` | 0/4/38/0 | 281 | benzol, companion |
| Cobalt Green | `#96d1aa` | 42/0/42/0 | 281 | benzol, companion |
| Pale King's Blue | `#a7d4e4` | 33/4/7/0 | 49 | frost, dark accent |
| Blue | `#006eb8` | 95/54/0/0 | 49 | frost, light accent |
| Olympic Blue | `#5a82b3` | 69/44/10/0 | 67 | olympic, dark accent |
| Dark Tyrian Blue | `#12354e` | 90/66/36/50 | 67 | olympic, light accent |
| Yellow Orange | `#f99d1b` | 0/45/100/0 | 288 | amber, dark accent |
| Sepia | `#644b1e` | 48/60/100/40 | 288 | amber, light accent |
| Taupe Brown | `#7a4456` | 30/70/35/40 | 288 | amber, companion |
| Apricot Orange | `#f68c50` | 0/55/75/0 | 328 | apricot, dark accent |
| Brick Red | `#a84222` | 22/84/100/18 | 328 | apricot, light accent |
| Vandyke Brown | `#4b3317` | 56/71/97/52 | 328 | apricot, companion |
| Light Porcelain Green | `#00908a` | 86/22/50/3 | 328 | apricot, companion |

Combinations 120, 49 and 67 have only two colours, so those candidates
have no companions. The CMYK of Dull Violet Black (magenta 106) is
copied as the dataset gives it.

Names keep the dataset's spelling ("Antwarp", "Sulpher").

## How the candidates were chosen

The first round (EIS-37) was ember, lagoon and coral. The owner liked
coral and lagoon most, so the second round adds more reds and pinks
(cameo, spinel, laelia), more greens and blues (benzol, sea, frost,
olympic) and two warm ones for range (apricot, amber). Combinations
whose colours could not pass the criteria below unchanged were skipped,
not adjusted. Salvia (139) was dropped because its light-mode Deep
Indigo `#051230` is almost black and does not read as an accent.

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
| cameo (120) | dark | Cameo Pink | 10.64 | 9.89 | 10.21 | 7.86 | 10.64 |
| cameo (120) | light | Pompeian Red | 6.22 | 6.90 | 6.71 | 6.89 | 6.22 |
| spinel (277) | dark | Spinel Red | 7.15 | 6.65 | 6.86 | 5.28 | 7.15 |
| spinel (277) | light | Rosolanc Purple | 4.76 | 5.28 | 5.13 | 5.27 | 4.76 |
| laelia (337) | dark | Laelia Pink | 7.72 | 7.17 | 7.40 | 5.70 | 7.72 |
| laelia (337) | light | Violet Carmine | 7.78 | 8.63 | 8.39 | 8.62 | 7.78 |
| sea (284) | dark | Sea Green | 7.54 | 7.01 | 7.23 | 5.57 | 7.54 |
| sea (284) | light | Dusky Green | 8.58 | 9.52 | 9.25 | 9.50 | 8.58 |
| benzol (281) | dark | Benzol Green | 5.48 | 5.09 | 5.25 | 4.04 | 5.48 |
| benzol (281) | light | Antwarp Blue | 5.03 | 5.58 | 5.42 | 5.57 | 5.03 |
| frost (49) | dark | Pale King's Blue | 12.42 | 11.55 | 11.91 | 9.17 | 12.42 |
| frost (49) | light | Blue | 4.82 | 5.35 | 5.20 | 5.35 | 4.82 |
| olympic (67) | dark | Olympic Blue | 4.97 | 4.62 | 4.77 | 3.67 | 4.97 |
| olympic (67) | light | Dark Tyrian Blue | 11.50 | 12.77 | 12.41 | 12.75 | 11.50 |
| amber (288) | dark | Yellow Orange | 9.30 | 8.64 | 8.92 | 6.87 | 9.30 |
| amber (288) | light | Sepia | 7.37 | 8.18 | 7.95 | 8.17 | 7.37 |
| apricot (328) | dark | Apricot Orange | 8.28 | 7.70 | 7.94 | 6.11 | 8.28 |
| apricot (328) | light | Brick Red | 5.46 | 6.06 | 5.89 | 6.05 | 5.46 |
| current | dark | `#ff4f1f` | 6.02 | 5.60 | 5.78 | 4.45 | 6.02 |
| current | light | `#ff4f1f` | 2.96 | 3.29 | 3.19 | 3.28 | 6.02 |

The picker shows the same ratios, computed in the app. The current orange
fails 3:1 on the light background, which is why light mode needs a darker
accent.

## Colour roles (secondary and tertiary)

After the second round the owner kept eight candidates (coral, spinel,
laelia, benzol, sea, olympic, apricot, amber) and asked to see each one
as a combination, not as a single accent. Each of these now has a
secondary colour and, where the combination allows, a tertiary colour,
both from its own combination.

Rules, checked by `test/core/design/palette_test.dart`:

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
only where sRGB cannot hold it. Hue drift stays under 7 degrees (HSL).

| Palette | Role | Wada colour | Source | Dark mode | Light mode |
| --- | --- | --- | --- | --- | --- |
| coral (332) | secondary | Dusky Green | `#004f46` | `#2c6e64` (L +0.110) | unchanged |
| coral (332) | tertiary | Deep Slate Olive | `#253122` | `#596756` (L +0.200) | unchanged |
| spinel (277) | secondary | Olive | `#837e31` | unchanged | unchanged |
| spinel (277) | tertiary | Dull Violet Black | `#1e0e3f` | `#675b93` (L +0.285) | unchanged |
| laelia (337) | secondary | Vistoris Lake | `#6d4145` | `#85575b` (L +0.080) | unchanged |
| benzol (281) | secondary | Cobalt Green | `#96d1aa` | unchanged | `#5d9672` (L -0.185) |
| benzol (281) | tertiary | Pale Lemon Yellow | `#ffefae` | unchanged | `#9a8b4d` (L -0.315) |
| sea (284) | secondary | Eugenia Red \| A | `#e2625e` | unchanged | unchanged |
| sea (284) | tertiary | Apricot Yellow | `#ffdd00` | unchanged | `#9f8a08` (L -0.265) |
| olympic (67) | secondary | Dark Tyrian Blue (dark), Olympic Blue (light) | `#12354e`, `#5a82b3` | `#456884` (L +0.185) | unchanged |
| apricot (328) | secondary | Light Porcelain Green | `#00908a` | unchanged | unchanged |
| apricot (328) | tertiary | Vandyke Brown | `#4b3317` | `#795e42` (L +0.160) | unchanged |
| amber (288) | secondary | Taupe Brown | `#7a4456` | `#8b5365` (L +0.055) | unchanged |

Laelia and amber have no tertiary (the only other colour is Black);
olympic is a two-colour combination, so its secondary is the other blue
of each mode. The light-mode tertiaries of coral, spinel and apricot are
very dark (Deep Slate Olive, Dull Violet Black, Vandyke Brown) and may
read close to the text colour.
