# Daniels VDOT pace model

Status: researched 2026-12-19 (EIS-39).

## The rule in this repo

`tool/reference/plan_generator/gen_lib.py` (`vdot_from`, `pace_for_frac`,
`race_time`, `run_paces`), ported in
`lib/features/plan/domain/pace_model.dart`:

- Oxygen cost: `VO2 = -4.60 + 0.182258 v + 0.000104 v²`, v in m/min.
- Sustainable fraction over t minutes:
  `0.8 + 0.1894393 e^(-0.012778 t) + 0.2989558 e^(-0.1932605 t)`.
- VDOT = oxygen cost of race speed / sustainable fraction.
- Training paces as fractions of VDOT: easy 0.62 to 0.70, threshold 0.88,
  interval 0.975.
- Marathon pace (Dart only): equivalent marathon race time per km.
- "Race pace" `r`: half marathon pace x 1.05 (triathlon run).

`mk.py`, the current plan, does not use paces. It prescribes effort by
talk test (RPE 3-4). The pace model is for later plans.

## What the sources say

1. **Daniels J, Gilbert J.** *Oxygen Power: Performance Tables for
   Distance Runners.* Tempe, Arizona, 1979. Original source of the
   equations. Not available online; I could not read it.
2. **Daniels J.** *Daniels' Running Formula*, 4th ed., Human Kinetics,
   2021. I could not read the book. Every claim below about the book comes
   from the secondary sources listed.
3. **Lee EJ, Snyder EM, Lundstrom CJ.** "Predictors of long-distance race
   performance in master runners." *J Hum Sport Exerc* 15(2):355-366,
   2020. doi:[10.14198/jhse.2020.152.10](https://doi.org/10.14198/jhse.2020.152.10)
   (read on [PMC10695480](https://pmc.ncbi.nlm.nih.gov/articles/PMC10695480/))
   - Cites Daniels & Gilbert 1979 and gives a worked example: 234.25 m/min
     gives a predicted VO2 of 43.8 ml/kg/min.
   - Check: the oxygen-cost formula in `gen_lib.py` gives
     -4.60 + 0.182258 x 234.25 + 0.000104 x 234.25² = 43.80. **Matches.**
4. **Bill Mill, "calculating vo2 max"**, personal notes,
   [notes.billmill.org](https://notes.billmill.org/fitness/calculating_v02_max.html).
   - Reproduces both equations with the same coefficients as
     `gen_lib.py` (attributing the fraction formula to omnicalculator.com).
     A blog, not a primary source. The sustainable-fraction coefficients
     are only confirmed at this level.
5. **VDOT O2 (Daniels' company), "Understanding Effort, Not Just Pace"**,
   2017, [news.vdoto2.com/?p=934](https://news.vdoto2.com/?p=934).
   - Gives intensities as % of HRmax: easy 65-79 %, marathon 80-90 %,
     threshold 88-92 %, interval 98-100 %. No % of VO2max.
6. **"Reading Daniels' Running Formula - Chapter 4"**, blog summary,
   [cdbaca.github.io](https://cdbaca.github.io/ssg/reading-daniels-running-formula-chapter-4.html)
   (edition not stated).
   - Gives % of VO2max: E 59-74 %, M 75-84 %, T 80-85 % (80-86 % for
     lesser-trained runners), I 95-100 %, R 105-120 %.

## Check of the fractions

Paces computed with the reference (`gen_lib.py`, identical to the Dart
port), seconds per km:

| VDOT | 5 km | E (0.70 to 0.62) | M | T (0.88) | I (0.975) |
| --- | --- | --- | --- | --- | --- |
| 30 | 30:41 | 7:39 to 8:23 | 6:52 | 6:24 | 5:54 |
| 40 | 24:06 | 6:07 to 6:44 | 5:27 | 5:06 | 4:41 |
| 50 | 19:56 | 5:07 to 5:38 | 4:31 | 4:15 | 3:55 |

- I could not read an official Daniels training-pace table, so these
  rows are **not verified** against the book.
- Easy 62-70 % and interval 97.5 % lie inside the ranges of source 6.
- Threshold 88 % lies **above** the 80-85 % (80-86 %) range of source 6.
  Source 6 is a blog summary and may be off; the HRmax figure of source 5
  (88-92 %) is a different unit and cannot settle it. See OD-5.

## Race pace factor 1.05

`racePaceSlowdown = 1.05` ("ca. 5 % langsamer als offener HM") has **no
source**. It is the reference author's heuristic for a half marathon at
the end of a triathlon. It is not Daniels' R (repetition) pace, which the
Dart doc already notes. See OD-6.

## Agreement with code

| Item | Code | Agrees? |
| --- | --- | --- |
| Oxygen-cost equation | `_oxygenCost` | yes, checked numerically (source 3) |
| Sustainable-fraction equation | `_sustainableFraction` | same coefficients as a secondary source (4); primary not read |
| E and I fractions | 0.62-0.70, 0.975 | inside the secondary ranges (6) |
| T fraction | 0.88 | above the secondary range (6), OD-5 |
| Race pace x 1.05 | `racePaceSlowdown` | no source, OD-6 |
| Dart port vs `gen_lib.py` | bit-for-bit tests | yes |
