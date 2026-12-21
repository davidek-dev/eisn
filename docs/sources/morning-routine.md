# Morning routine (mobility and core), levels 1 to 7

Status: researched 2026-12-19 (EIS-39).

## The rule in this repo

`MR_LEVELS`, `mr_level` and `morgenroutine` in
`tool/reference/plan_generator/sessions.py`, ported in
`lib/features/plan/domain/morning_routine.dart`:

- 15 min: cat-cow, world's greatest stretch, then glute bridge, plank,
  side plank, dead bug, calf raise, single-leg stand, and from level 5 an
  extra (Copenhagen plank short, later plank with shoulder taps).
- Levels rise with the plan week (1 in weeks -4/-3 up to 7 in weeks
  21-27). Each level adds sets, seconds or a harder variant.
- Reduced weeks drop one set per exercise (single-leg stand excepted).
- Frequency in the superseded plan (`gen.py`): Monday and Wednesday, so
  twice a week, plus a short activation on Saturday (`mr_short`).
  `mk.py` has no morning routine; it has a 5 min follow-up after each
  run instead (see `run-walk-progression.md`).
- In the app the weekdays come from `morningRoutineDays`, a function of
  the chosen run days: two days a week, not consecutive, preferably rest
  days. See OD-12 in `open-decisions.md`.

## What the sources say

1. **American College of Sports Medicine.** "Progression models in
   resistance training for healthy adults." *Med Sci Sports Exerc*
   41(3):687-708, 2009.
   doi:[10.1249/mss.0b013e3181915670](https://doi.org/10.1249/mss.0b013e3181915670)
   - Novices: 8-12 RM loads, 2-3 days a week. Local muscular endurance:
     light loads for high repetitions (> 15), short rests (< 90 s).
   - The routine is bodyweight, 2-3 sets of 6-15 reps or short holds, twice
     a week. That fits the frequency and endurance guidance in broad
     terms. The exact numbers per level are not derived from it.
2. **Garber CE, Blissmer B, Deschenes MR, et al.; ACSM.** "Quantity and
   quality of exercise for developing and maintaining cardiorespiratory,
   musculoskeletal, and neuromotor fitness in apparently healthy adults."
   *Med Sci Sports Exerc* 43(7):1334-1359, 2011.
   doi:[10.1249/mss.0b013e318213fefb](https://doi.org/10.1249/mss.0b013e318213fefb)
   - Resistance and neuromotor (balance, agility, coordination) exercise
     on 2-3 days a week. Flexibility: a total of 60 s per exercise on
     at least 2 days a week.
   - The 2 x 30 s stretches in `mk.py` and `regeneration` give exactly
     60 s per stretch.
3. **Lauersen JB, Bertelsen DM, Andersen LB.** "The effectiveness of
   exercise interventions to prevent sports injuries: a systematic review
   and meta-analysis of randomised controlled trials." *Br J Sports Med*
   48(11):871-877, 2014.
   doi:[10.1136/bjsports-2013-092538](https://doi.org/10.1136/bjsports-2013-092538)
   - 25 trials, 26 610 participants. Strength training RR 0.315,
     proprioception RR 0.550, multiple exposures RR 0.655, **stretching
     no effect** (RR 0.963).
   - Supports the strength and balance parts of the routine and of the
     easy-run follow-up. Does not support stretching for injury
     prevention (relevant to the main-run follow-up, OD-7).
4. **McGuine TA, Keene JS.** "The effect of a balance training program on
   the risk of ankle sprains in high school athletes." *Am J Sports Med*
   34(7):1103-1111, 2006.
   doi:[10.1177/0363546505284191](https://doi.org/10.1177/0363546505284191)
   - RCT, 765 athletes. Balance training roughly halved ankle sprains
     (RR 0.56). Supports single-leg stand work. The trial's own dose was
     not compared with the routine's.
5. **Harøy J, Clarsen B, Wiger EG, et al.** "The Adductor Strengthening
   Programme prevents groin problems among male football players: a
   cluster-randomised controlled trial." *Br J Sports Med* 53(3):150-157,
   2019. doi:[10.1136/bjsports-2017-098937](https://doi.org/10.1136/bjsports-2017-098937)
   - One exercise (Copenhagen adduction), three progression levels, three
     times a week in preseason, once a week in season. Groin problems 41 %
     lower (OR 0.59).
   - Supports the Copenhagen plank as an exercise. Population is football
     players, not runners. The routine uses short holds (2 x 15-20 s); the
     trial's exact sets and reps were not read.
6. **Alfredson H, Pietilä T, Jonsson P, Lorentzon R.** "Heavy-load
   eccentric calf muscle training for the treatment of chronic Achilles
   tendinosis." *Am J Sports Med* 26(3):360-366, 1998.
   doi:[10.1177/03635465980260030301](https://doi.org/10.1177/03635465980260030301)
   - 15 patients, 12 weeks of eccentric calf training, all back to
     running. Treatment for an existing tendinosis, not prevention. Only
     loosely related to the "lower over 3 s" calf raise variant.

No source was found for core exercises (plank, side plank, dead bug) as
injury prevention for runners specifically.

## Assessment

- The building blocks (strength, balance, 2-3 days a week, 60 s
  stretching) are supported by ACSM and by the injury-prevention
  meta-analysis.
- The **level table itself** (exact sets, reps, seconds per level and the
  week bands) has no source. These are the reference author's numbers.
- The "minus one set in reduced weeks" rule follows the deload rule, see
  `deload.md`.

## Agreement with code

| Item | Code | Agrees? |
| --- | --- | --- |
| Dart port vs `sessions.py` | `morningRoutineLevels`, `morningRoutineLevelFor` | yes (tested) |
| Frequency (2 a week in `gen.py`) | not encoded in the Dart port yet | fits ACSM 2-3 days |
| Level numbers | reference numbers | no source found |
| Stretch dose 2 x 30 s | `mk.py`, `regeneration` | yes, 60 s total (Garber 2011) |
