# Run/walk progression

Status: researched 2026-12-19 (EIS-39).

## The rule in this repo

From `tool/reference/plan_generator/mk.py`, ported in
`lib/features/plan/domain/run_walk_plan.dart`:

- Runs on 6 days a week; Friday is the only rest day.
- Main run and easy run alternate.
- Main runs `(repeats, run s, walk s)`: (6,60,120) (8,60,120) (8,90,120)
  (8,90,90) (6,120,120) (7,120,120).
- Easy runs: (5,60,120) (5,60,120) (6,60,120) (6,60,120) (5,90,120)
  (6,90,120).
- Every session: 5 min brisk walk, the block, 5 min walk, then 5 min
  stretching (main run) or 5 min runner strength (easy run).
- Running "so slowly that you can speak in whole sentences (RPE 3-4)".

The superseded triathlon plan (`sessions.py`, `runs_for_week`) had 3 run
days a week (Tue, Thu, Sun) in its early run/walk weeks, with similar
run/walk blocks. Later weeks added a Wednesday run and brick runs.

## What the sources say

1. **Galloway J.** *The Run-Walk-Run Method.* Meyer & Meyer, 2016.
   - I could not read the book. What I read is Galloway's own site:
     [jeffgalloway.com/training/run-walk](https://www.jeffgalloway.com/training/run-walk/)
     and [Beginning Running](https://www.jeffgalloway.com/training/beginning-running/).
   - The site gives no fixed beginner ratio or weekly frequency. It
     points to his "Magic Mile" tool to pick a ratio, advises more
     frequent walk breaks "when you hear huffing and puffing", and says
     "Never radically increase the amount of exercise".
   - Its injury claims ("could almost eliminate injury") come from his
     own coaching observations, not from a trial.
2. **NHS Couch to 5K**, NHS (UK), pages
   [Get running with Couch to 5K](https://www.nhs.uk/live-well/exercise/running-and-aerobic-exercises/get-running-with-couch-to-5k/)
   and [Better Health](https://www.nhs.uk/better-health/get-active/get-running-with-couch-to-5k/),
   read 2026-12-19.
   - 9 weeks (or longer), **3 runs a week "with rest days in between"**.
   - Week 1: 1 min run, 1 min 30 s walk. Goal: 30 min continuous running.
   - A public-health program, not a trial. It is the closest widely used
     comparison for a plan that starts from zero.
3. **Hottenrott K, Ludyga S, Schulze S, Gronwald T, Jäger FS.** "Does a
   run/walk strategy decrease cardiac stress during a marathon in
   non-elite runners?" *J Sci Med Sport* 19(1):64-68, 2016.
   doi:[10.1016/j.jsams.2014.11.010](https://doi.org/10.1016/j.jsams.2014.11.010)
   - 42 non-elite runners. Run/walk and running only finished in similar
     times; run/walk had "less (muscle) discomfort". Supports run/walk as
     a valid method, not any specific ratio or progression.
4. **Bok D, Rakovac M, Foster C.** "An Examination and Critique of
   Subjective Methods to Determine Exercise Intensity: The Talk Test,
   Feeling Scale, and Rating of Perceived Exertion." *Sports Med*
   52(9):2085-2109, 2022.
   doi:[10.1007/s40279-022-01690-3](https://doi.org/10.1007/s40279-022-01690-3)
   - The talk test and RPE are valid for marking the ventilatory
     threshold. Supports "speak in whole sentences" as the easy-pace cue.
     The abstract gives RPE 10-11 at the ventilatory threshold without
     naming the scale (the values suggest Borg 6-20). The plan's "RPE 3-4"
     is on a 0-10 scale and was not checked against it.

Weekly volume and single-session progression are covered in
[`weekly-volume.md`](weekly-volume.md).

## Assessment

- Run/walk as the method: supported (Hottenrott 2016; Galloway as
  practice).
- Talk-test easy pace: supported (Bok 2022).
- The **specific interval tables** (`H`, `L`): no source found. They are
  the reference author's numbers.
- **Frequency**: `mk.py` runs 6 days a week from the start. The NHS
  program and the superseded triathlon plan both use 3 runs a week with
  rest days between (the triathlon plan in its early weeks). No source was found that supports 6 run/walk days a
  week for a restart. See OD-4.
- **Progression speed**: +44 % run minutes week over week and +50 %
  single-session jumps, see `weekly-volume.md` and OD-1, OD-2.

## Agreement with code

| Item | Code | Agrees? |
| --- | --- | --- |
| Dart port vs `mk.py` | tables, alternation, Friday rest | yes (tested day by day) |
| Run/walk method | yes | supported |
| Interval tables | reference numbers | no source found |
| 6 runs a week | `generateRunWalkPlan` | differs from NHS C25K (3), OD-4 |
| Easy pace by talk test | text in `mk.py` | supported |
