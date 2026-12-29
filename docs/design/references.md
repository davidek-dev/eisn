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

## Direction for the redesign (owner, 2026-12-28)

Design canvas (private): https://claude.ai/artifact/UGmp4SQc6FRJQQsuLXup8Q

**Page "Round 7, calmer" is the approved design (2026-12-28): build this.**
Round 5 stays as the fallback. From **round 8** these screens are approved
too (2026-12-28): run tab, strength tab, the way, all runs (rings), easier
(pulse over pace), best hour, widgets, countdown, "first 4 km" and
"where does it hurt" (his strongest favourite). Later rounds are proposals until he approves
them; never change the pages of round 5 and 7.

- Home: the week on top (tap a day), one big picture to swipe (today's ring,
  every run with pace, twelve weeks), a big start button that always stays
  above the navigation, more tiles below when scrolling.
- Black means looking, a full colour means it is recording: run coral,
  walking breaks dark red, stretching and routine green, strength sand,
  later bike ochre and swim blue. A pause goes back to black. These screens
  and the big-number view (tap the ring) are the owner's favourites: build
  them exactly as drawn.
- Colour per sport stays on the recording screens. Using it on the home
  screen as well was tried in round 6 and did not convince him; home keeps
  the colours of round 5.
- "How was it?" and the routine summary in greens (round 6) are approved.
- Calm beats complete: small type steps, no faint dots without meaning,
  few cards (round 7).
- Graphs nobody else has, drawn from his own data, are what excites him most.
- Milestones in five metals (kupfr., bronz., silbr., gold., eisn.) are a
  favourite, because every animation means something. He wants more of them,
  several per metal. Never reward training through pain or skipping rest.
- He likes the lock screen that fills the whole display (round 9). Test
  branch: `lock-screen-test` (PR #51), not checked on the phone yet.
- He likes the clay city, most of all the close-up with the light on the
  facades. The first card did not carry the eisn. look enough.
- Sharing: both cards of round 10 (city inside the training ring, close-up)
  are approved. The light clay look is the default, by far his favourite.
- Calendar: usable comes first. The creative ones of round 8 to 10 were
  rejected ("a bit too creative"). Round 11 is a plain month grid with a bar
  per day, the chosen day below with start, move and shorter, and a list
  view. **Approved (2026-12-29): build this one.**
- Achievements are the biggest success of the redesign, above all their
  animations: every animation means something, an unlock moment after the
  run, a wall with all goals. Such animations are welcome elsewhere, but not
  everywhere.
- Round 12: 14 ladders with 51 steps plus 8 single goals. A ladder shows the
  same picture one size up per metal (10 runs are ten dots, 1000 runs a
  galaxy). Steps count totals, so a break or a rest day never takes anything
  away. "Good call" (stopping because of pain) stays single: no ladder, so
  nobody collects it. The shapes are in `tool/reference/goals/shapes.js`.
- The seven colour themes stay, coral is the default (2026-12-29). Every
  colour that belongs to a theme follows the choice: charts, recording
  screens, the notification and the metal "eisn.". Only kupfr. to gold. are
  fixed. All shades come from `lib/core/design/ink.dart`.
- The app is dark only.
- `tool/screens/` renders every main screen with sample data; the workflow
  "screens" runs it.
- Built on the branch `redesign` (2026-12-29): home, calendar, recording,
  summary, how was it, where does it hurt, run, strength, recovery, body,
  together, all runs, best hour, the way, goals (without "calmer", which
  needs a pulse, and "all three", which needs swimming and riding).
  Also built: sharing with the clay city (`lib/features/city/`, ADR 0007) and
  new cue sounds. The spoken coach waits for his choice of voices.
  The map behind a run and "same way" (all runs on one route, replay
  against the first) are built too. Sounds: he chose "glass", pure, with a
  short ring. Voices: English Kokoro "Heart" is his best so far, no German
  one yet.
  Spoken coach, decided 2026-12-29: the model runs in the app and speaks
  freely. 100 MB or somewhat more is fine, several times that is not. The
  app ships without a voice and loads only the one for the chosen language;
  switching the language removes the other. He picks the exact model before
  anything is built in, and wants clearly better ones than the first round.
  German, round 2: Kartoffel-TinyVoca (CC BY 4.0, about 27 MB) is by far his
  favourite. Best voices: m22 "casual male" (v0.2) and s06 (v0.3), then
  s13 (v0.6), f06 and f01 (v0.2). The final pick is still open.
  One version for all voices, the newest (0.3.3), to keep it simple.
  Still open: your week, easier (needs
  a pulse), widgets, change today, profile, reminders, first start.
- One strong graphic per screen with calm space around it. Turning
  everything into dots was tried and rejected (round 3).
- Dot-matrix numbers for results. What to do next in thin plain type. No
  explaining sentences on main screens. No text below 15.
- Sleep hours only make sense with how rested he feels: ask once a morning.
- Body fat and BMI on a scale with the healthy range (sources to be added
  in `docs/sources/` when it is built).
- Routes: every run on the same loop, average, best, and a replay against
  the first run.
- Health Connect values are stored in the app on every read, so the history
  grows beyond what Health Connect gives out.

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
