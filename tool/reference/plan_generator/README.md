# Plan generator (reference)

The Python scripts that produced the printable training plans before
eisn. existed. They are the **source of truth for the plan engine port**
(EIS-8, EIS-9, EIS-10). The Dart implementation must reproduce their
output day by day.

They are kept as a snapshot and are not part of the app. Texts inside are
German because the PDFs were German. Do not refactor these files; port
the logic instead.

| File | Contains | Ported in |
| --- | --- | --- |
| `gen_lib.py` | Daniels VDOT formulas (`vdot_from`, `run_paces`, `race_time`), time formatting, bike speed model | EIS-9 |
| `sessions.py` | Week index, deload weeks, morning routine levels 1-7, gym phases, run/walk sessions, test sessions | EIS-8 |
| `mk.py` | Run plan 18.11.-01.12.2026: main run and easy run alternating, Friday off, run/walk intervals | EIS-8, EIS-10 |
| `gen.py`, `build.py` | Triathlon masterplan and LaTeX layout (historic, triathlon is paused) | not ported |

## Key rules encoded here

- Rest day is Friday. Every other day has a run.
- Main run and easy run alternate. Intervals are `(repeats, run_seconds, walk_seconds)`.
- Main runs: `(6,60,120) (8,60,120) (8,90,120) (8,90,90) (6,120,120) (7,120,120)`.
- Easy runs: `(5,60,120) (5,60,120) (6,60,120) (6,60,120) (5,90,120) (6,90,120)`.
- Every session: 5 min brisk walk before, 5 min walk after, then 5 min mobility (main run) or 5 min runner strength (easy run).
- Pain traffic light: 0-2/10 and not getting worse: continue. 3-4 or getting worse: stop, next day walk only. 5+, limping or point pain on bone: pause and see a doctor.
- Deload every 4th week (`DELOAD` in `sessions.py`).

## Running

`mk.py` and `gen.py` expect the files in one folder and a LaTeX
installation with `pdflatex`. They are only needed to regenerate the
reference output for golden tests.

## Golden fixtures (EIS-10)

`python tool/reference/plan_generator/export_golden.py` imports the
reference (no LaTeX needed) and writes `test/fixtures/golden/*.json`:

- `run_walk_mk.json`: the run/walk plan of `mk.py`, day by day.
- `morning_routine_sessions.json`: week Mondays, routine level, deload
  and reduced weeks, and every routine step (exercise, variant, sets,
  amount with unit, per side, hold, rest) from `sessions.py` and
  `gen.py`. German step names map to Dart enum names through exact-match
  tables in the exporter; an unknown step fails the export.

`test/features/plan/domain/reference_golden_test.dart` compares the Dart
engine against them. When two reference plans disagree, the most recent
one wins: for 18.11.-01.12.2026 that is `mk.py`, not `runs_for_week` in
`sessions.py`. When a rule changes on purpose (for example after EIS-39
cites new sources), regenerate the fixtures deliberately and commit them
with the Dart change.
