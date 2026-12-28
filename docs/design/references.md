# Design references

Visual references collected by the owner, with a note on what eisn. takes
from each. Agents read this before visual work (design system, components,
motion). Links only: never copy third-party code, prompts or images into
the repo. Rebuild ideas in Flutter with our own tokens.

## Ground rules

- Our tokens (`lib/core/design/`) and the rules in `.claude/rules/ui.md`
  always win over a reference.
- References for the web (React, CSS, WebGL) are inspiration for look and
  motion, not code to port.
- Shader effects are highlights, at most one or two per screen. Measure on
  the Pixel 9 Pro, respect `MediaQuery.disableAnimations` and fall back to
  a plain frosted look where shaders are not available (tests, Skia).

## Main inspirations

- RonDesignLab and Nixtio (Dribbble): overall language, type, spacing.
- Nothing phones: dot-matrix type and dot patterns as accents.
- Sanzo Wada, *A Dictionary of Color Combinations*: palette direction for
  the palette: coral (combination 332) with its secondary and tertiary
  role colors (EIS-37, EIS-55, WCAG AA). See `docs/sources/colour-wada.md`.
- Owner's brand brief for the app icon, wordmark and startup animation:
  `docs/design/brand/design-brief.md`.

## Direction for the redesign: "A, night map" (owner, 2026-12-28)

Design canvas (private): https://claude.ai/artifact/UGmp4SQc6FRJQQsuLXup8Q

The owner found the app too much tiny text and too few design elements. Of
two directions he picked A: dark, big numbers, charts made of dots, the run
on a stylised map.

- Liked most: the dot ring after a training, the map, the week of rings.
- A graphic first, then one number, then at most one or two words. No
  explaining sentences on main screens. No text below 15.
- Dot-matrix numbers for results. What to do next (for example 8 x 1 min)
  in thin plain type, because it has to be read quickly.
- History everywhere: weight, body fat, sleep, running pace and feel in
  **body**, one view that lines them up by week, statistics and routes in
  **run**.

## Scrolltide set (tweet by @himanshubuildss, 2026-12-18)

Source: https://x.com/himanshubuildss/status/2133933169007071652

Six web components shown in the video. Owner's verdict on 2026-12-19:
most of them are already done better in eisn. Worth taking:

| Component | What it is | Take for eisn. | Status |
| --- | --- | --- | --- |
| Dot particle states ("Mull") | A cloud of dots that morphs and animates between AI states: reading, recalling, weighing, searching, drafting, listening, planning, dreaming, converging | **Yes, the concept.** Not the donut shape itself, but dots that form and dissolve shapes with smooth motion. Use for AI coach states, voice logging ("listening"), loading and empty states. Fits the dot-matrix accents. | wanted |
| Fluted Glass | Reeded glass over an image, bends the picture into vertical strips | **Yes.** Privacy cover for progress photos in **body**: photos sit behind fluted glass until tapped. Also usable for hero images. | candidate |
| Inlet | Compact sidebar with sections, projects, storage meter and profile, plus a narrow icon rail | **Maybe.** Ideas for a quick switcher or a tablet layout; the icon rail with active pill. | candidate |
| Vellum | Stacked folders with cards peeking out | no, done better in eisn. | - |
| Swell | Music player card over a photographic background | no, done better in eisn. | - |
| Rime | Frosted weather card with a forecast curve | no, done better in eisn. | - |

### Notes for building the dot particle concept

- Points on a Fibonacci sphere (or any target shape) projected to 2D, drawn
  with a `CustomPainter`. Each state is a target point set plus a motion
  rule (drift, orbit, pulse, scatter). Transitions tween every dot from its
  old to its new position with `Motion.move`.
- Start with 300 to 600 dots and measure frame time on the Pixel before
  going higher. A fragment shader is the fallback if `CustomPainter` is too
  slow.
- Dots use the foreground color with one accent dot or accent pulse, never
  a rainbow. Reduce motion: show the final shape, no animation.
- Label under the shape in lowercase, like the rest of the app
  ("listening", "planning").

### Notes for fluted glass

- `BackdropFilter` with `ImageFilter.shader` and a reeded-glass fragment
  shader (vertical strips, per-strip horizontal offset and slight blur).
- Candidate packages to evaluate before writing our own:
  `flutter_shader_kit` (has a reeded glass effect), `liquid_glass_lens`
  (frosted fallback when shaders are unavailable). Check license, size and
  maintenance first.

## Other link collections from the same tweet

Web-oriented, useful for layout and motion ideas:

- scrolltide.co/components (UI blocks), scrolltide.co (prompts for 3D and
  scroll websites), scrolltide.co/shaders (animated shader backgrounds)
- navbar.gallery (navigation bars), cta.gallery (calls to action)
- styles.refero.design (styles of real products)

## Adding a reference

Add a row with the link, what it is, what eisn. takes from it and a status
(wanted, candidate, no). Note the owner's verdict with a date.
