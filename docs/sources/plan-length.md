# Plan length, progression after run 12 and taper

Status: researched 2026-12-20 (EIS-64). Read: NHS pages in full, Higdon
program descriptions only through secondary listings (see "What I could not
read"). The decisions are in `adr/0003-plan-length.md` and
[`open-decisions.md`](open-decisions.md) (OD-1, OD-2, OD-11, OD-16, OD-17).

## The rule in this repo

Code: `run_walk_extension.dart` (the numbers), `plan_length.dart` (limits),
`generateRunWalkPlan(extension: ...)` (sessions).

- Runs 1 to 12 are the `mk.py` tables, unchanged.
- After run 12 the plan goes week by week. The last run day of a week is the
  long run, every other run day is an easy run (easy = 540/840 of the long
  run, the ratio of the last reference pair).
- The long run of the first extension week is chosen so that the handover
  from the reference weeks, which have another shape (long and short runs
  alternate), is not a jump: the highest long run (at least the first
  reference run, 6 min) for which the first two weeks stay within the limits
  below. Then it grows evenly to the peak for the distance, by at most 10 %
  a week. A longer plan grows more gently; a plan too short stays below the
  peak and does not speed up.
- Every run is held to at most 10 % more run time than the longest run done
  in the last 30 days (OD-2). After 30 days without a run there is nothing
  to compare with and the run is held to the first reference run (6 min), so
  a return after a long break starts small.
- Every 7 days up to a run are held to at most 10 % more run time than the
  most done in any 7 days of the last 30 (OD-1, OD-11). Without skipped runs
  this only binds at the handover. After skipped runs it keeps the week from
  jumping: the easy runs come from the schedule, so without this cap they
  would run at full size beside a capped long run.
- Where it is tested: for all 127 sets of run days, from the first extension
  run on, the 7 days up to every run are within 10 % of the most done in any
  7 days of the last 30, and the first two calendar weeks within 10 % of the
  week before. Deload weeks (every 4th plan week) are lighter, and the week
  after grows from the last loading week, so the weekly check is against the
  most done in the last 30 days, not the deload week. Also with 1 and 2 weeks off, with skipped long runs
  and with 3 weeks off. Run times are rounded down to 15 s, so the rolling 7-day checks allow
  2 min of slack; the calendar-week check after the handover has none.
- Exception: the 12 reference runs break the limits themselves (OD-1, OD-2).
  Where the reference alone is already above the limit in a window, the
  extension cannot help and is not blamed.
- The last 2 weeks taper: the run time is 59 % (week 1) and 40 % (week 2) of
  the peak week, so 41 % and 60 % less.
- Sessions under 30 min run time are blocks of at most 10 min with 3 min walk
  between; from 30 min the run has no walk break.
- Every week is held to +10 % on the run time the sessions really have: the
  long run and the easy run are each checked after rounding down to 15 s, so
  the sum of a week is at most 10 % over the last loading week. This is
  tested without an allowance for all 127 sets of run days and all four
  distances.
- Minimum length = weeks before the 13th run + loading weeks to reach 97 %
  of the peak at +10 % a week (on the rounded run times, deload weeks every
  4th plan week not growing) + 2 taper weeks. It is found on the generated
  progression. Maximum suggested length = 2 x minimum. A
  plan is never shortened to fit a date.

Results for the owner's 28:00 5 km, starting Tuesday 15.12.2026. The
minimum depends on the run days. The columns are the run-day sets Tue, Wed,
Thu, Sat, Sun (2, 3, 4, 6, 7) and Tue, Thu, Sun (2, 4, 7); the last column is
the range over all 127 sets:

| Distance | Peak long run | Min weeks {2,3,4,6,7} | Min weeks {2,4,7} | Range, all sets |
| --- | --- | --- | --- | --- |
| 5 km | 37 min | 25 | 29 | 18 to 38 |
| 10 km | 74 min | 36 | 40 | 29 to 49 |
| half marathon | 118 min | 42 | 46 | 36 to 56 |
| marathon | 236 min | 53 | 56 | 45 to 65 |

## Plans compared

| Plan | Length | Runs a week | Notes |
| --- | --- | --- | --- |
| NHS Couch to 5K | 9 weeks | 3 | From zero to 30 min continuous. Week 3 to 4 run time +78 %, week 4 to 5 +67 % in the longest run (8 to 20 min). |
| Higdon Novice 10K | 8 weeks | not read | Aimed at new runners but assumes they can already run. |
| Higdon Novice 1 half marathon | 12 weeks | not read | Long run 4 mi (week 1) to 10 mi (week 11). Works best if you can already run 30 min and about 10 mi a week. |
| Higdon Novice 1 marathon | 18 weeks | 4 | Long run 6 mi to 20 mi in week 15, every third week steps back, 3 week taper, no speedwork. |
| Galloway marathon to finish | 30 weeks (listing only) | not read | Not verified. |

What these plans agree on, and what the app takes from them:

1. Three phases: build up to 30 min of running, grow one long run, taper.
   The app has the same three phases.
2. One long run a week, the rest shorter. The app does the same, and the
   "one long run" is what makes the weekly limit easy to keep for any number
   of run days.
3. The peak long run is about the race distance for 5 km and 10 km, about
   three quarters of it for the half marathon and the marathon (Higdon:
   10 of 13.1 mi, 20 of 26.2 mi). Used as 100 % and 76 %.
4. The plans for longer races assume a base. The app starts from zero, so it
   adds the weeks to build the base. That is why its minimum is longer than
   any of them.

## What the sources say about the load limits

All of this is in [`weekly-volume.md`](weekly-volume.md). In short: the +10 %
weekly rule has no direct support (Buist 2008 RCT: no effect; Nielsen 2014:
a trend only above +30 %; Frandsen 2025: weekly ratio unrelated to injury,
but a single run more than 10 % over the longest run of 30 days is). The
owner asked for the conservative choice, so the extension keeps both limits
(OD-1, OD-2, OD-11). The cost is a longer plan than the published ones, see
the table in OD-11.

## Taper

Bosquet L, Montpetit J, Arvisais D, Mujika I. "Effects of tapering on
performance: a meta-analysis." *Med Sci Sports Exerc* 39(8):1358-1365, 2007.
doi:[10.1249/mss.0b013e31806010e0](https://doi.org/10.1249/mss.0b013e31806010e0)
(read at abstract level, see [`deload.md`](deload.md)): best strategy is a
2 week taper with training volume cut by 41 to 60 %, intensity and frequency
kept.

- Sourced: 2 weeks, 41 to 60 % less volume.
- Heuristic: the split 41 % then 60 %. Any split inside the range fits the
  study.
- Extrapolation: the studies were in trained athletes, not beginners. And a
  taper before a 5 km from zero is mostly a rest week. Higdon uses 3 weeks
  before a marathon; the app uses 2 for every distance.
- Intensity: the app has no intensity work in this phase, so only the volume
  is tapered. Frequency is kept.

## Unsourced numbers (flagged)

| Number | Where | Why it is there |
| --- | --- | --- |
| Easy run = 540/840 of the long run | `easyShare` | Ratio of the last reference pair. No source. |
| 10 min blocks, 3 min walk, continuous from 30 min, run times rounded down to 15 s | `_intervalFor` | Shape taken from NHS weeks 5 to 9. The NHS walks 3 to 5 min between 5 to 10 min runs. Block size is a choice. |
| Minimum plan aims 3 % above the peak | `_peakMargin` | Rounding to 15 s and whole seconds costs a few seconds a week. |
| Maximum suggested length = 2 x minimum | `PlanLengthLimits.maxWeeks` | Higdon marathon 18 weeks against Galloway 30 is a spread of about 1.7. A longer plan is only gentler, never less safe. |
| Middle of the easy pace range for the peak run | `peakLongRunSeconds` | Neither end is better supported (OD-5). |
| 76 % of the distance for half and marathon | `longRunShare` | From Higdon programs, secondary source. |
| Deload every 4th plan week in the extension, 80 % of the last loading week | `deloadEvery`, `deloadShare` | Decided by the owner on 2026-12-20 (OD-3, EIS-92): keep the rule of `.claude/rules/domain.md`. The rhythm is unsourced; Higdon steps back every third week (secondary source). The 80 % is this app's choice. The week after a deload grows from the last loading week, not from the deload week, so the weekly +10 % limit holds. The first and the last loading week are never deload weeks. Each deload adds about one week to the minimum. |
| Split of the taper 41 % / 60 % | `taperShares` | See above. |

## What I could not read

- The Higdon pages on halhigdon.com returned 404. Lengths and long run
  distances come from TrainingPeaks listings and a Human Kinetics excerpt
  (secondary). The weekly mileage tables were not read.
- Galloway's marathon page had no plan; the 30 weeks is a listing title.
- The NHS table was read in full from the NHS Couch to 5K running plan page.

## Agreement with code

| Item | Code | Agrees? |
| --- | --- | --- |
| 10 % a week and 10 % over the 30 day longest run | extension, tested for all 127 run day sets | by construction (OD-1, OD-2, OD-11) |
| First 12 runs | `mk.py` tables | no, they break the limits, kept as an exception (OD-1, OD-2) |
| Taper length and amount | `taperShares` | length and range yes, split is a heuristic (OD-17) |
| Minimum length per distance | `planLengthLimits` | derived from the limits, peak shares are secondary (OD-16) |
