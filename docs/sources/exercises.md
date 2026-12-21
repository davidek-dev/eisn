# Exercise library: doses, cues and targets

Status: researched 2026-12-19 (EIS-39). Covers
`assets/exercises/exercises.json` (32 exercises, loaded by
`lib/features/exercises/`).

## Where the content comes from

- **Doses** (`dosage`): mostly copied from the reference
  (`sessions.py`, `mk.py`). The table below checks each one.
- **Cues** (`cues`): mostly English versions of the German exercise
  glossary ("Übungslexikon") in `tool/reference/plan_generator/build.py`,
  or of the step texts in `sessions.py`. That glossary was itself written
  for the printed plans and has no cited source. Some cues were written
  by an agent in EIS-14 with no reference text at all.
- **Targets** (`target`): written by an agent in EIS-14. The reference
  names a target for one exercise only (Copenhagen plank: "Kräftigt die
  Adduktoren").
- **Contraindications**: 31 of 32 exercises have none. Only
  `pogo_jumps` has two, taken from the reference (`RIR_TXT["PW"]` and the
  pain traffic light).

Evidence for the exercise *types* (strength, balance, stretching,
Copenhagen) is in [`morning-routine.md`](morning-routine.md). No source
was found for any individual cue wording.

## Which source wins

When the superseded triathlon plan (`gen.py`, `sessions.py`) and `mk.py` disagree on an
exercise, a dose or a cue, `mk.py` wins: it is the current running plan
and the newest plan wins (see "Which plan wins" in `docs/sources/README.md`). The library
records the winning value and the dose check below names where the
other source differs.

The default dose of `pogo_jumps` (3 x 20) is the power-phase dose of
week 13 in the superseded plan, an advanced-phase dose. The library marks
it with `"advancedDose": true` and the exercise detail screen says so in a
short note; there is no level gate.

## Dose check

Buckets: **a** = dose matches the reference; **b** = exercise is in the
reference but the JSON default differs from its main use; **c** = dose
not in the reference, written by an agent.

| id | JSON default | Reference | Bucket |
| --- | --- | --- | --- |
| cat_cow | 1 x 10 | `morgenroutine`: 10 slow reps | a |
| worlds_greatest_stretch | 1 x 5 per side | `morgenroutine`: 5 per side | a |
| glute_bridge | 2 x 12 | MR level 1; `mk.py` easy run 2 x 12 | a |
| single_leg_glute_bridge | 2 x 8 per side | MR level 3 | a |
| plank | 2 x 20 s | MR level 1 | a |
| side_plank_knees | 2 x 15 s per side | MR level 1 | a |
| side_plank | 2 x 20 s per side | MR level 3 | a |
| side_plank_hip_dips | 3 x 40 s per side | MR level 7 | a |
| dead_bug | 2 x 6 per side | MR level 1 | a |
| calf_raise | 2 x 15 | `mk.py` easy run; MR level 2 | a |
| single_leg_calf_raise | 2 x 10 per side | MR level 3 | a |
| single_leg_calf_raise_slow_lowering | 3 x 12 per side | MR level 5 | a |
| single_leg_stand | 2 x 30 s per side | `mk.py` easy run; MR level 2 | a |
| single_leg_stand_eyes_closed | 2 x 20 s per side | MR level 4 | a |
| copenhagen_plank_short | 2 x 15 s per side | MR level 5 | a |
| plank_shoulder_taps | 2 x 20 | MR level 7 ("2 x 20 Taps") | a |
| leg_swings | 1 x 10 per side | `mr_short`: 10 per leg each direction | a |
| bodyweight_squat | 2 x 10 | `mr_short` | a |
| calf_stretch_wall | 2 x 30 s per side | `mk.py` main run; `regeneration` | a |
| standing_hamstring_stretch | 2 x 30 s per side | `regeneration` | a |
| half_kneeling_hip_flexor_stretch | 2 x 30 s per side | `mk.py` main run; `regeneration` | a |
| pigeon_stretch | 1 x 60 s per side | `regeneration` | a |
| open_book | 1 x 8 per side | `regeneration` | a |
| bird_dog | 2 x 8 per side | `gym_b` phase AA: `max(2, s-1)` x 8 per side, 3 s hold | a |
| lateral_band_walk | 2 x 15 per side | `gym_b` phase AA: `max(2, s-1)` x 15 steps each direction | a |
| pallof_press | 2 x 12 per side | `gym_a` phase AA: `max(2, s-1)` x 12 | a |
| goblet_squat | 2 x 12 | `gym_a` AA: `s` x 12, s = 3 in normal main weeks, 2 in prep and deload weeks | b |
| romanian_deadlift | 2 x 12 | `gym_a` AA, same as goblet squat | b |
| reverse_lunge | 2 x 10 per side | `gym_a` AA: `max(2, s-1)` x 10 | a |
| step_up | 3 x 8 per side | `gym_a` PW: `s` x 8 | a |
| bulgarian_split_squat | 3 x 8 per side | `gym_a` MS weeks 5-7: 3 x 8 (2 x 8 in deload week 8) | a |
| pogo_jumps | 3 x 20 | `gym_a` PW: `s` x 20 | a |

All doses in bucket a are the reference author's numbers. Being copied
correctly does not make them sourced; see `morning-routine.md`.

## Cues and targets that need an owner check

Every `target` is agent-written. Every cue below has no published source.
Cues marked **agent** have no reference text; the rest translate the
reference glossary or step text.

| id | Cue origin | Target to check |
| --- | --- | --- |
| cat_cow | glossary | spine |
| worlds_greatest_stretch | glossary; "hold 2 s" from `morgenroutine` | hips, hip flexors, thoracic spine |
| glute_bridge | glossary; "hold 2 s" from `morgenroutine` | glutes, hamstrings |
| single_leg_glute_bridge | glossary | glutes, hamstrings |
| plank | glossary | abdominals, trunk |
| side_plank_knees | glossary | obliques, lateral hip |
| side_plank | glossary | obliques, lateral hip |
| side_plank_hip_dips | glossary; "10 times" from MR level 7 | obliques, lateral hip |
| dead_bug | glossary; "move slowly" from `morgenroutine` | deep abdominals |
| calf_raise | glossary | calves |
| single_leg_calf_raise | glossary | calves |
| single_leg_calf_raise_slow_lowering | glossary; "3 s" from MR level 5 | calves |
| single_leg_stand | glossary | ankle and foot stability, balance |
| single_leg_stand_eyes_closed | glossary; "once you are steady" **agent** | ankle and foot stability, balance |
| copenhagen_plank_short | glossary | adductors (reference agrees) |
| plank_shoulder_taps | glossary | abdominals, anti-rotation, shoulders |
| leg_swings | `mr_short` step; "hold on to something" **agent** | hips |
| bodyweight_squat | **agent** | quadriceps, glutes |
| calf_stretch_wall | `regeneration` step | calves |
| standing_hamstring_stretch | `regeneration` step; "back straight, lean forward" **agent** | hamstrings |
| half_kneeling_hip_flexor_stretch | **agent** ("squeeze the glute, shift the hips") | hip flexors |
| pigeon_stretch | **agent** | glutes, hip rotators |
| open_book | **agent** (the reference names it only) | thoracic spine |
| bird_dog | glossary; "hold 3 s" also in `gym_b` | trunk, glutes, back extensors |
| lateral_band_walk | glossary; "steps in each direction" from `gym_b` | glutes, lateral hip |
| pallof_press | glossary | abdominals, anti-rotation |
| goblet_squat | glossary; "technique before weight" from `RIR_TXT` | quadriceps, glutes |
| romanian_deadlift | glossary | hamstrings, glutes |
| reverse_lunge | **agent** | quadriceps, glutes |
| step_up | glossary | quadriceps, glutes |
| bulgarian_split_squat | glossary | quadriceps, glutes |
| pogo_jumps | glossary and `gym_a` PW step | calves, Achilles tendon, foot stiffness |

## Open points

- No dose is agent-written; every default traces to the reference.
- Goblet squat and Romanian deadlift default to the prep/deload dose
  (2 sets), not the main-week dose (3 sets) (OD-9).
- Contraindications are empty for 31 exercises (OD-10).
