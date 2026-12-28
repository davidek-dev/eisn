# Sources

Everything the app's training logic relies on, in one place, so agents and
humans check the same facts instead of relying on memory.

Rules for this folder:

- Prefer Markdown summaries over PDFs. A summary is searchable with grep
  and costs a fraction of the tokens of a PDF page.
- Every summary names its source with author, title, year and a link.
- Copyrighted books are summarized in our own words, never copied.
- No personal health data. Training logs and photos never go into the repo.

## Training science

| Topic | Source | Used in |
| --- | --- | --- |
| Run/walk progression from zero | Galloway, *The Run-Walk-Run Method*, Meyer & Meyer, 2016 | plan engine, first weeks |
| VDOT and training paces | Daniels, *Daniels' Running Formula*, 4th ed., Human Kinetics, 2021 | pace model, `gen_lib.py` |
| Intensity distribution (about 80/20) | Seiler, "What is best practice for training intensity and duration distribution in endurance athletes?", *Int J Sports Physiol Perform* 5(3), 276-291, 2010 | week structure |
| Fitness-fatigue model | Banister, Calvert, Savage, Bach, "A systems model of training for athletic performance", *Aust J Sports Med* 7, 57-61, 1975 | research track, EIS-26 |
| Weekly volume and session spikes | [weekly-volume.md](weekly-volume.md): Buist 2008, Nielsen 2014, Damsted 2018, Frandsen 2025 | safety limits, `mk.py` progression |
| Deload and taper | [deload.md](deload.md): Bell 2023, Coleman 2024, Bosquet 2007 | `plan_week.dart` |
| Plan length, progression after run 12, taper | [plan-length.md](plan-length.md): NHS Couch to 5K, Higdon novice plans (secondary), Bosquet 2007, Frandsen 2025 | `run_walk_extension.dart`, `plan_length.dart` |
| Run/walk progression | [run-walk-progression.md](run-walk-progression.md): Galloway, NHS Couch to 5K, Hottenrott 2016, Bok 2022 | `run_walk_plan.dart` |
| Daniels VDOT check | [daniels-vdot.md](daniels-vdot.md): equations and fractions checked | `pace_model.dart` |
| Morning routine | [morning-routine.md](morning-routine.md): ACSM 2009, Garber 2011, Lauersen 2014, McGuine 2006, Harøy 2019 | `morning_routine.dart` |
| Pain traffic light | [pain-traffic-light.md](pain-traffic-light.md): Silbernagel 2007 | pain check |
| Pacing of the guided training | [guided-training.md](guided-training.md): ACSM 2009 for the lifting speed, the rest is our choice | `guided_plan.dart` |
| Exercise library | [exercises.md](exercises.md): dose, cue and target check | `assets/exercises/exercises.json` |
| Open decisions | [open-decisions.md](open-decisions.md): where code and sources differ | owner |

## Implementation references

| Topic | Where |
| --- | --- |
| Original plan logic | [`tool/reference/plan_generator/`](../../tool/reference/plan_generator/) |
| Strava API terms (no AI use of API data) | Strava API Agreement, read through Health Connect only, see `docs/ARCHITECTURE.md` |
| Accent colour candidates (Sanzo Wada) | [`colour-wada.md`](colour-wada.md) |
| Flutter architecture guide | official Dart and Flutter agent plugin, skill `flutter-apply-architecture-best-practices` |

## Which plan wins

`mk.py` is the current running-only plan. `gen.py` (with `sessions.py`) is
the superseded triathlon masterplan. When they disagree, the newest plan
(`mk.py`) wins. Content that exists only in `gen.py`, such as pogo jumps,
does not conflict with `mk.py`; it is kept as library content and marked
where it is not a starting dose.

## Adding a source

1. Write a short Markdown summary in this folder: what it says, which
   numbers we use, where in the code.
2. Add a row to the table above.
3. If the source changes a rule in the plan engine, add an ADR.
