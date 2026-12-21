# Design brief: icon, wordmark and motion

Written by the owner on 2026-12-19 in German, translated here. The
reference images were generated with Google Gemini and stay with the owner
(not in the repo); the file names below are only for the owner's lookup.

## 1. Context

- **App name:** `eisn.` (always lowercase, with a trailing dot)
- **Category:** personal running and strength training app
- **Style:** modern, flat, premium. Inspired by **Nothing Phone** design
  (a real dot-matrix / LED display feel) and **Japanese minimalism**. Calm,
  precise, a lot of negative space.
- **Don'ts:** no gradients, no 3D, no shadows, no gloss, no "magic"
  effects (sparks, radar waves), no busy mockups. Everything should feel
  functional, clear and grounded.

## 2. Palette (dark and light mode)

| Role | Dark | Light |
| :--- | :--- | :--- |
| Primary (accent) | `#F58E84` (coral red) | `#CB2F43` (deep scarlet) |
| Secondary (green) | `#48897E` | `#307167` |
| Tertiary (olive) | `#596756` | `#253122` |
| Background | `#0A0A0B` | `#F4F3F0` |
| Surface | `#141416` | `#FFFFFF` |
| Text | `#F2F2F0` | `#121214` |
| Muted text | `#838386` | `#686866` |
| Lines | `#2B2B2E` | `#D6D4CF` |

The source of truth is `lib/core/design/tokens.dart` and
`docs/sources/colour-wada.md`.

## 3. Reference drafts and what the owner likes

Each grid holds four numbered drafts.

1. **`01_einzel_icon_e_punkt.png`, `07_referenz_e_punkt_clean.png`:** the
   final single motif. A very thin, geometric lowercase "e" in off-white
   (`#F4F3F0` / `#F2F2F0`) with a small, proportional coral dot
   (`#F58E84`). The main reference for proportion and stroke weight.
2. **Grid 01–04, all four liked:**
   - `01 / "e."`: extremely clean, calm app icon. **Chosen as the app
     icon (owner, 2026-12-19).**
   - `02 / DOT MATRIX`: a coral disc of dots like a real LED display. For
     use inside the app or in animations.
   - `03 / "eisn."`: strong, reduced wordmark in a light geometric sans
     with the dot in coral.
   - `04 / STRIDE`: a curved running line combined with the coral dot.
3. **Grid 05–08, favourite `07 / DUAL LANES`:** a minimal double line like
   two running lanes, with the coral dot.
4. **Grid 13–16, favourite `13 / "e." + DOT MATRIX`:** the clean thin "e"
   with a small coral dot-matrix dot. Liked as a loading indicator: the
   dotted-dot idea. `16 / GEOMETRIC "eisn."` is also liked.
5. **Grid 17–20, favourite `19 / CADENCE & REPS "e."`:** reduced lines
   with rhythmic dots (cadence, repetitions).
6. **Grid 21–24, favourites `21 / DOTTED CADENCE STRIDE` and
   `23 / INTERVAL MATRIX "e."`:** clear geometric shapes with rhythmic dots,
   or with the dot-matrix dot at the end.

## 4. Startup and loading animation (splash)

- **Principle:** go from the app icon (`e.`, draft 01) to the wordmark
  (`eisn.`, draft 03). Afterwards the small dot becomes a calm dot-matrix
  loading indicator.
- **What works:**
  - The "e" resolving from dots at the start, like an LED / dot-matrix
    display.
  - The coral dot stays **proportionally small**, never a huge dot next to
    `eisn.`.
  - The **cadence run (dot-matrix ripple):** the "e" builds up dot by dot,
    the dots travel in primary (`#F58E84`) and secondary (`#48897E`) like a
    short running trail to the right into `eisn.`, and the small dot pulses
    calmly at running rhythm.
- **Avoid:**
  - Effects that feel too "magic" (sparks, radar waves, heavy glow).
  - Transitions that are too static or dull (a hard blink like an old
    terminal).
- **Owner's GIF favourites:** the one where the "e" opens into a coral
  dot-matrix halo and resolves into `eisn.` (liked most, but must be
  smoother), and the one where the "e" dissolves into dots that drift into
  `eisn.` (alternative). All animations count as inspiration.

## 5. Prompt for further AI image sessions

> You are my brand and motion designer for my personal running and
> strength training app "eisn." (lowercase, with a dot). Follow the
> attached reference images strictly (especially
> `01_einzel_icon_e_punkt.png`, `02_grid_entwuerfe_01_bis_04_favoriten.png`
> and the favourites 07, 13, 19, 21, 23). Style: modern, flat, premium,
> inspired by Nothing Phone (an authentic dot-matrix look) and Japanese
> minimalism, a lot of negative space, no gradients, 3D or shadows, not
> "magic" or playful, but calm, athletic, precise and functional. In dark
> mode use `#0A0A0B` (background), `#F2F2F0` (text and lines), `#F58E84`
> (primary coral accent) and optionally `#48897E` (secondary green).
