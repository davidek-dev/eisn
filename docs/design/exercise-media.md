# Exercise media: how to show a demo of each exercise

Status: spike result for EIS-108, researched 2026-12-21. No app code.
Feeds EIS-21 (guided training start mode) and EIS-14 (exercise data).

Rules that frame this: no paid APIs, no backend
([ADR 0001](../adr/0001-on-device-first.md)), nothing with an unclear
licence goes into the repo. Facts below were checked on the pages linked.
"Estimate" means my own number, not a measurement. "Not verified" means I
could not confirm it.

## Recommendation in short

1. Draw the demo ourselves, in code: one simple figure (a stick or
   capsule body) in Flutter, animated between two or three poses per
   exercise. The poses are a few lines of JSON per exercise, stored next
   to the cues in `assets/exercises/`.
2. Why: zero licence risk, almost no app size, uses the theme colours,
   works in dark mode, respects reduced motion (show the end pose still),
   and I can write and test it. Rive and 3D need an editor and art skills
   we do not have in the loop.
3. First step: the 10 morning routine exercises (below), about 2 to 3 days
   of work including the figure itself. Then about 1 to 2 hours per extra
   exercise (estimate).
4. Do not use any scraped exercise GIF or image set. The big free-looking
   ones have unclear or non-free image rights.
5. Keep Rive as the upgrade path if the code-drawn figure looks too plain.
   Filming ourselves is the fallback for exercises the figure cannot show.

## 1. Format options

Sizes are for about 60 exercises and are estimates unless a source is
given.

| Option | Look | Size for 60 | Effort per exercise | Flutter support | Licence of the tool |
|---|---|---|---|---|---|
| Code-drawn figure from pose keyframes (recommended) | Clean, abstract, themeable | Under 100 KB of JSON | 1 to 2 h once the figure exists | Plain Flutter (`CustomPainter`), no package | Ours |
| Rive vector animation | Polished 2D, state machines, themeable | 2 to 5 MB (20 to 80 KB each) | 1 to 3 h in the Rive editor | `rive` 0.14.11, MIT, 1.95k likes, verified publisher, uses native runtime `rive_native` ([pub.dev](https://pub.dev/packages/rive)) | MIT runtime. Editor terms for exported files: not verified |
| Lottie vector animation | Flat 2D, After Effects look | 2 to 6 MB (30 to 100 KB each) | 2 to 4 h in After Effects or a Lottie editor | `lottie` 3.8.2, MIT, 4.59k likes, pure Dart ([pub.dev](https://pub.dev/packages/lottie)) | MIT runtime |
| Looped video (MP4 or WebM) | Real people, most realistic | 10 to 30 MB (200 to 500 KB each at short loops) | Filming and editing, 1 to 3 h each | `video_player`, one decoder per clip, loop gaps are possible | Our own footage is ours |
| Animated WebP or GIF | Same as video, lower quality | 10 to 40 MB | Same as video | `Image.asset` plays WebP and GIF; no controls | Our own footage is ours |
| Image sequence (2 to 3 stills per move, cross-faded) | Static photos or drawings | 3 to 8 MB | 30 min each | Plain `Image` | Depends on the source |
| 3D model on device | Rotatable model | 1 to 3 MB for one character plus 30 to 150 KB per clip | Needs a rigged character and an animation clip each | `flutter_scene` is marked early preview, needs Impeller and Flutter GPU preview, may break ([pub.dev](https://pub.dev/documentation/flutter_scene/latest/)); WebView viewers are heavy | Depends on assets |

Notes:

- Lottie says its default playback uses the exported frame rate, "the most
  power-friendly option" ([pub.dev](https://pub.dev/packages/lottie)).
  Rive can draw with its own renderer or the Flutter one
  ([pub.dev](https://pub.dev/packages/rive)). Neither page states a size
  cost for the app; I did not measure it.
- 3D is rejected for now: the only native Flutter route is experimental
  and the animation assets that fit exercises do not exist as free packs
  (section 2).
- A code-drawn figure is not a "model" in the 3D sense, but it moves, can
  be tinted with the signal colours, and can highlight the working muscle
  group by colouring a body part.

## 2. Free sources

Checked against our 32 exercises in `assets/exercises/exercises.json`.

| Source | What it is | Licence (as found) | Redistribute in app? | Verdict |
|---|---|---|---|---|
| [free-exercise-db](https://github.com/yuhonas/free-exercise-db) | 800+ exercises, JSON plus 2 JPG per exercise | Data: Unlicense. Images: README says "Do not assume they are public domain; review copyright ownership" | Data yes. Images: no, rights unclear. [Issue 13](https://github.com/yuhonas/free-exercise-db/issues/13) says some look taken from ExRx.net and asks for removal; [issue 12](https://github.com/yuhonas/free-exercise-db/issues/12) has no answer on image rights | Do not use the images |
| [hasaneyldrm/exercises-dataset](https://github.com/hasaneyldrm/exercises-dataset) | 1,324 exercises with GIFs | Code and text: MIT. Media: "(c) Gym visual", reuse under their terms, README advises getting your own licence | No | Do not use |
| [wger](https://wger.de/api/v2/exerciseimage/?limit=3&format=json) exercise images | Open exercise database, 402 images in the API | Per image, set by the uploader: CC-BY-SA 3 or 4 per the [licence list](https://wger.de/api/v2/license/); author named per image. The repo README says data licence is "see individual entries" ([FSF entry](https://directory.fsf.org/wiki/Wger)) | Yes in principle, with author, licence and link shown. Share-alike applies to the images and any adaptation of them. Whether it spreads to the app is a legal question, not verified | Possible for static photos only; see coverage below |
| [exercemus/exercises](https://github.com/exercemus/exercises) | wger-based JSON with a per-exercise licence and author field | MIT for code, per-exercise licence for data and media | Same as wger | Same as wger; useful as an attribution format |
| Quaternius [Universal Animation Library](https://quaternius.com/packs/universalanimationlibrary.html) | 120+ rigged humanoid animations (FBX, GLB, Blend) | CC0, "free to use in personal, educational and commercial projects" | Yes | No exercise clips mentioned (locomotion, combat, emotes); would need our own clips on its rig. Page lists no push-up, squat or plank |
| Mixamo | Free rigged characters and animations | Royalty-free for commercial projects per [Adobe FAQ](https://helpx.adobe.com/creative-cloud/faq/mixamo-faq.html); raw files may not be redistributed, only baked into a product (Adobe community post, 2022, believed still valid) | Raw FBX in a public repo: no | Do not commit the files. Not verified: current terms |
| CMU mocap database | Motion capture, includes some exercises | "Free for all uses", may be included in commercial products, not resold ([mirror](https://paperswithcode.com/dataset/cmu-motion-capture); official page not read) | Likely yes | Raw mocap needs retargeting and cleanup, too much work for 60 moves. Derived sets such as AMASS are non-commercial |
| [LottieFiles](https://help.lottiefiles.com/hc/en-us/articles/900002438343-Can-I-use-a-free-animation-on-Lottiefiles-for-commercial-business-use) free animations | Community Lottie files | Lottie Simple License on public files; some are Creative Commons; check each file | Per file | Almost no exercise-specific moves; not verified for ours |

### wger coverage of our exercises

Static photos only (no animation). From the English entries in the wger
exercise list (988 entries, 290 with at least one image), matched by name.
"Photo" means an image exists; quality not reviewed.

| Our id | wger match | Photo |
|---|---|---|
| glute_bridge | Glute Bridge | yes |
| plank | Plank (9 images) | yes |
| plank_shoulder_taps | Plank Shoulder Taps | yes |
| bird_dog | Bird Dog | yes |
| pallof_press | Pallof Press | yes |
| goblet_squat | Dumbbell Goblet Squat | yes |
| romanian_deadlift | Dumbbell Romanian Deadlift | yes |
| reverse_lunge | Dumbbell Rear Lunge, Reverse lunges | yes |
| step_up | Step-ups | yes |
| bulgarian_split_squat | Bulgarian Squat with Dumbbells | yes |
| pigeon_stretch | Pigeon Stretch | yes |
| calf_raise | Standing Calf Raises | yes |
| calf_stretch_wall | Standing Calf Stretch | yes |
| half_kneeling_hip_flexor_stretch | Hip Flexor Stretch | yes |
| cat_cow, side_plank, dead_bug, single_leg_glute_bridge, copenhagen_plank_short, leg_swings, open_book, pogo_jumps | entry exists, no image | no |
| world's greatest stretch, single_leg_stand, side_plank_knees, side_plank_hip_dips, single-leg calf variants, lateral_band_walk, bodyweight_squat, standing_hamstring_stretch | no clear match, or match without image | no |

So wger would cover about 14 of 32 with a still photo from many different
authors and styles. That is the wrong look for a design the owner wants
polished, and it brings share-alike and per-image attribution. Treat it as
a reference for form checks, not as shipped media.

Where files would live if we ship anything: `assets/exercises/media/<id>/`
with a `SOURCES.md` listing author, licence and URL per file. No file
goes in without a row there.

## 3. How other apps show demos

Only what I could confirm. Gaps are marked.

| App | Format | Extras | Source |
|---|---|---|---|
| Hevy | Animation per exercise, about 450 exercises | How-to text, primary and secondary muscles | Hevy's own [comparison page](https://www.hevyapp.com/compare/strong/) (marketing). Loop length and camera angle: not verified |
| Strong | About 250 exercises with how-to text, many with animation | Instructions | Same Hevy page (competitor claim). Not verified |
| Nike Training Club | Trainer video; drill videos on demand | Trainer shows alternatives in some programs | [Nike help](https://www.nike.com/help/a/ntc-info). Loop and angle: not verified |
| Apple Fitness+ | Trainer video; extra trainers show easier or harder versions | Modifications in every workout | [Apple support](https://support.apple.com/en-lk/guide/watch/apd38b301b3b/7.0/watchos) |
| Fitbod | Multi-angle HD videos plus written instructions | Instructions | Search snippet of the Fitbod App Store listing; the page itself was not opened. Not verified |
| Freeletics | Video loops with male and female demonstrators | A review notes missing on-screen explanation and counting | [Forum thread](https://forum.freeletics.com/t/animation-type-change/16144), [TechRadar](https://www.techradar.com/news/freeletics-helped-me-work-up-to-my-first-workout). 3D animation claim: not found |
| Seven | Reviews praise the exercise visualisations | Not verified whether figures are mannequins | [App Store](https://apps.apple.com/app/650276551) |
| Muscle and Motion (reference for 3D) | Colour-coded 3D animations of muscles | Muscle highlighting | [Muscle & Motion](https://muscleandmotion.com/strength-training-app) |

I could not verify loop lengths, camera angles or tempo cues for any of
them from public pages. What I can say from the pages above: the common
pattern is one short looped demo per exercise, shown next to or above the
timer, with the name, muscles, a few written cues and a way to make it
easier or harder. That matches `cues`, `target` and the variant ids we
already have (for example plank, side plank on knees, side plank, side
plank with hip dips). Owner should open Hevy, NTC and Seven once on a phone
and note loop length and angle; this takes ten minutes and replaces my
gap.

The owner named Withings as a design reference. Its exercise media was not
checked, since Withings is a health tracker, not an exercise-demo app.

## 4. Plan for the first 10

The morning routine in `docs/sources/morning-routine.md` uses cat-cow,
world's greatest stretch, glute bridge, plank, side plank, dead bug, calf
raise, single-leg stand, plus from level 5 the short Copenhagen plank. The
first ten are those nine plus side plank on knees (easier plank variant).

| Step | What | Effort (estimate) |
|---|---|---|
| 1 | Figure widget: side or 3/4 view, 10 joints, capsule limbs, theme colours, loop with ease, reduced motion shows the end pose | 1 to 2 days |
| 2 | Pose format in `exercises.json`: `poses: [{t, joints...}]`, loop time, optional highlighted body part | 2 h |
| 3 | Author 10 exercises; check each against a reference (wger photos, physio sources in `docs/sources/exercises.md`) | 10 to 15 h |
| 4 | Show next to the timer in EIS-21, with cues and target muscle as text | part of EIS-21 |

Size: under 20 KB of JSON for 10 exercises. Scaling: the same format for
the other 22 existing exercises, then new ones; about 1 to 2 hours each.
Any agent can add poses; the owner reviews on the phone.

Risks:

- Form accuracy: wrong joint angles teach a wrong move. Each pose set needs
  a reviewer pass against a source, and the cues stay as the main teaching.
- Look: a stick figure can read as cheap. Mitigation: invest in the one
  figure (shading, rounded limbs, subtle motion blur), and compare with
  Withings-style restraint before building 60. Rive is the next step if
  this fails the owner's taste test.
- Lying and floor moves (dead bug, open book) are hard to read from the
  side. Allow a per-exercise camera angle in the JSON.
- Stretch holds (pigeon, hip flexor) barely move; a slow breathing
  animation is fine, with the hold timer as the main visual.
- Rive and Lottie: authoring needs a person in an editor; I cannot do that.
  Rive editor terms for the exported files are not verified.

## Decisions for the owner

1. Approve the code-drawn figure as the demo format for v0.3, with Rive as
   the upgrade path? Or do you prefer to film the exercises yourself (real
   person, 10 clips, about 3 MB, you do the filming)?
2. Is a stick or capsule figure good enough for the look, or do you want a
   more illustrated character? That decides between code-drawn and Rive.
3. Do you accept wger photos (CC-BY-SA, per-author credits in an About
   screen) for the exercises where a still photo helps, or no third-party
   media at all?
4. Should muscle highlighting be part of the first version, or later?
5. Please look at Hevy, NTC and Seven once and tell me what you want to
   copy (loop length, angle, extras). I could not verify these.
