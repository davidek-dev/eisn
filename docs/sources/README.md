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

## Implementation references

| Topic | Where |
| --- | --- |
| Original plan logic | [`tool/reference/plan_generator/`](../../tool/reference/plan_generator/) |
| Strava API terms (no AI use of API data) | Strava API Agreement, read through Health Connect only, see `docs/ARCHITECTURE.md` |
| Accent colour candidates (Sanzo Wada) | [`colour-wada.md`](colour-wada.md) |
| Flutter architecture guide | official Dart and Flutter agent plugin, skill `flutter-apply-architecture-best-practices` |

## Adding a source

1. Write a short Markdown summary in this folder: what it says, which
   numbers we use, where in the code.
2. Add a row to the table above.
3. If the source changes a rule in the plan engine, add an ADR.
