# Open decisions: code vs. published guidance

Every place found in EIS-39 where the plan rules differ from what the
sources say, or where no source was found. The owner decides these; no
rule or number in code has been changed. Details and citations are in the
linked topic files.

| ID | Topic |
| --- | --- |
| OD-1 | Week-over-week run volume in `mk.py` |
| OD-2 | Single-session spikes in `mk.py` |
| OD-3 | Fixed deload every 4th week |
| OD-4 | Run days per week: fixed 6 vs. user choice |
| OD-5 | Slow end of the easy pace range |
| OD-6 | Race pace factor 1.05 |
| OD-7 | Stretching as the main-run follow-up |
| OD-8 | Pain traffic light thresholds and 24 h check |
| OD-9 | Prep-level doses, cues and targets in the exercise library |
| OD-10 | Missing contraindications in the exercise library |
| OD-11 | The +10 % weekly safety limit itself |
| OD-12 | Morning routine days with 5 run days |
| OD-13 | Size of the next-goal step |
| OD-14 | Goal-based training paces |
| OD-15 | Adapting the plan after a skipped run |
| OD-16 | Plan length: minimum, maximum and target date |
| OD-17 | Taper before the last day of the plan |

## OD-1: week-over-week run volume

- **Current rule:** `mk.py` main and easy run tables. Run minutes go from
  42 (18.11.-24.11.) to 60.5 (25.11.-01.12.), **+44 %**. Time in the
  run/walk block goes from 118 to 132.5 min, +12 %.
- **Evidence:** documented project limit is +10 % weekly. Nielsen 2014: a
  trend to more distance-related injuries above +30 % in novices
  (HR 1.59, P = .07). Damsted 2018: very limited evidence overall.
  [`weekly-volume.md`](weekly-volume.md)
- **Proposed change:** either cap run minutes per rolling 7 days at
  +10 % (or at most +30 %), or define the +10 % rule on total time in the
  block, which `mk.py` already nearly meets (+12 %).
- **Impact:** a slower first month if capped on run minutes; the tables
  `H`/`L` and the golden tests would change. Defining the rule on block
  time changes no numbers.

## OD-2: single-session spikes

- **Current rule:** main run run-minutes 6, 8, 12, 12, 12, 14. Jumps of
  +33 % and +50 % over the longest previous session.
- **Evidence:** Frandsen 2025 (5205 runners): a session > 10 % longer
  than the longest run in the last 30 days is linked to more overuse
  injuries. Cohort was experienced runners and measured distance.
  [`weekly-volume.md`](weekly-volume.md)
- **Proposed change:** add a rule "no session more than 10 % above the
  longest run of the last 30 days" to the plan engine, measured in run
  minutes for run/walk sessions.
- **Impact:** new domain rule and tests; `mk.py`-style tables would need
  more, smaller steps. Extrapolates the study to beginners.

## OD-3: fixed deload every 4th week

- **Current rule:** `deloadWeeks = {4, 8, 12, 16, 20, 24}` from
  `sessions.py` (superseded triathlon plan), listed as a safety limit in
  `.claude/rules/domain.md`.
- **Evidence:** deloading is "under-researched" and how to integrate it
  "is unknown" (Bell 2023 Delphi). No source found for a fixed 3:1 rhythm
  for runners. The 2-week taper length matches Bosquet 2007.
  [`deload.md`](deload.md)
- **Proposed change:** keep the 3:1 rhythm, but relabel it in docs as
  coaching practice instead of science. Optionally allow a deload
  triggered by the pain light or fatigue instead of only by calendar.
- **Impact:** docs only if kept. A triggered deload is a new feature.

## OD-4: run days per week, fixed 6 vs. user choice

- **Current rule:** `generateRunWalkPlan`: every day except Friday.
- **Evidence:** NHS Couch to 5K uses 3 runs a week "with rest days in
  between"; the superseded triathlon plan also used 3 in its early
  run/walk weeks. No source found
  for 6 run/walk days a week for a beginner or restart.
  [`run-walk-progression.md`](run-walk-progression.md)
- **Owner input (2026-12-19):** the number of run days should be a
  choice made when the plan is generated, not a fixed rule. The owner
  currently plans to run Tuesday to Thursday plus Saturday and Sunday
  (5 days), and that may change later.
- **Proposed change:** make run days a plan setting: the user picks the
  weekdays at plan creation and can change them later. Main and easy
  runs keep alternating over the chosen days. The weekly volume and
  single-session limits (OD-1, OD-2, OD-11) still apply whatever days are
  chosen. Open sub-question: whether to show a hint when more than 3-4
  days are chosen in the first weeks, since the only public beginner
  program found (NHS C25K) uses 3.
- **Impact:** `generateRunWalkPlan` takes a set of weekdays instead of
  the fixed Friday rest; a plan settings screen; tests. Keeping the `mk.py`
  golden test needs the default "every day but Friday".
- **Status (EIS-51):** done. `generateRunWalkPlan` takes the weekdays, the
  default stays "every day but Friday", and the plan setup screen
  (settings, plan) lets the owner pick them. Starting the plan stores the
  days and begins the progression today, because the engine replays the
  progression from its start and a changed day set would recount past
  runs. Still open: the hint for more than 3-4 run days, and the weekly
  and single-session limits (OD-1, OD-2, OD-11), which no code enforces
  yet.

## OD-5: slow end of the easy pace range

- **Current rule:** `easySlowFraction = 0.62` (`gen_lib.py`,
  `pace_model.dart`).
- **Evidence:** for a 20:00 5 km, the reference gives easy 5:08 to
  5:39 min/km; a third-party Daniels VDOT calculator gives 5:06 to 5:28.
  M, T and I match within 1 s/km, so only the slow easy end differs
  (about 11 s/km slower). No official Daniels table was read.
  [`daniels-vdot.md`](daniels-vdot.md)
- **Proposed change:** keep 0.62 (slower easy running is the safe
  direction), or tune it to match the book once someone checks the
  table.
- **Impact:** easy pace display only; `mk.py` does not use paces, so no
  effect on the current plan.

## OD-6: race pace factor 1.05

- **Current rule:** `racePaceSlowdown = 1.05`, half-marathon pace + 5 %
  for the triathlon run.
- **Evidence:** no source found. Author heuristic.
  [`daniels-vdot.md`](daniels-vdot.md)
- **Proposed change:** mark it as a heuristic in the code docs (done in
  this issue), or drop it until a triathlon plan returns.
- **Impact:** none on the current run plan.

## OD-7: stretching as the main-run follow-up

- **Current rule:** after a main run, 5 min static stretching (calf and
  hip flexor, 2 x 30 s); after an easy run, 5 min strength.
- **Evidence:** Lauersen 2014 meta-analysis: stretching has no injury
  prevention effect (RR 0.963); strength (RR 0.315) and balance
  (RR 0.550) do. The 2 x 30 s dose itself matches ACSM (60 s per stretch).
  [`morning-routine.md`](morning-routine.md)
- **Proposed change:** keep stretching for comfort, or replace the
  main-run follow-up with strength/balance work.
- **Impact:** follow-up exercise lists and tests in `run_walk_plan.dart`.

## OD-8: pain traffic light thresholds and 24 h check

- **Current rule:** continue at 0-2/10, stop at 3-4 or worsening, doctor
  at 5+ / limping / bone point pain.
- **Evidence:** the published pain-monitoring model (Silbernagel 2007, as
  described by Habets 2021) allows up to 5/10 during activity if symptoms
  settle within 24 h. It is a rehab model for Achilles tendinopathy. The
  bone-pain rule has no source found.
  [`pain-traffic-light.md`](pain-traffic-light.md)
- **Proposed change:** keep the stricter thresholds; add the 24 h /
  next-morning check ("pain the next morning higher than before: next
  session walk only").
- **Impact:** one more question in the future pain check-in; no change to
  existing code (not implemented yet).

## OD-9: exercise library doses

- **Current rule:** every library dose traces to the reference, but
  `goblet_squat` and `romanian_deadlift` default to 2 x 12, the prep and
  deload dose, while normal main weeks use 3 x 12. All cue wording and
  all targets lack a published source; several cues and all targets were
  written by an agent.
- **Evidence:** no source for the numbers or the wording.
  [`exercises.md`](exercises.md)
- **Proposed change:** decide whether library defaults should be the
  main-week dose; owner reviews the cues and targets marked in
  `exercises.md`.
- **Impact:** `assets/exercises/exercises.json` only.

## OD-10: missing contraindications

- **Current rule:** 31 of 32 exercises have no contraindications.
- **Evidence:** none read; the reference has none except for jumps.
  [`exercises.md`](exercises.md)
- **Proposed change:** owner reviews at least the loaded exercises
  (Bulgarian split squat, step-up, Romanian deadlift, goblet squat) and
  adds the pain traffic light as a general rule for all exercises.
- **Impact:** content only.

## OD-11: the +10 % weekly safety limit itself

- **Current rule:** `.claude/rules/domain.md` treats "max +10 % weekly
  volume" as a non-configurable safety limit. It is not implemented.
- **Evidence:** the 10 % rule failed in an RCT (Buist 2008); the
  week-to-week ratio showed no link with injury in the largest cohort
  (Frandsen 2025); the session-level spike did.
  [`weekly-volume.md`](weekly-volume.md)
- **Proposed change:** keep +10 % weekly as a conservative cap, but add
  the single-session rule (OD-2), and state in docs that the weekly
  number is convention, not evidence.
- **Impact:** wording in `domain.md`, `README.md`, `reviewer.md`; the
  rule engine (not built yet) checks both.

## OD-12: morning routine days for any number of run days

- **Current rule:** `mk.py` has no morning routine; `gen.py` schedules it
  on Monday and Wednesday. `morningRoutineDays` (in
  `morning_routine_schedule.dart`) is a function of the run days: always
  two days a week, never on consecutive days, on rest days when two
  non-consecutive rest days exist, otherwise on a run day (after the
  run), as far apart as possible, earliest in the week. For run days
  Tue, Wed, Thu, Sat, Sun it gives Monday and Friday.
- **Evidence:** ACSM 2009 and Garber 2011 recommend resistance and
  neuromotor work on 2 to 3 days a week with rest between sessions; two
  days is the lowest sourced frequency, chosen as the most conservative.
  `gen.py` also uses two. No source ties the number of routine days to
  the number of run days, or gives a minimum gap to a hard run.
  [`morning-routine.md`](morning-routine.md)
- **Open:** should fewer run days get a third routine day (the sources
  allow 3)? Should the day before a main run stay free? Should the
  `gen.py` short Saturday activation (`mr_short`) come back?
- **Impact:** `morningRoutineDays` only.

## OD-13: size of the next-goal step

- **Current rule:** `suggestNextGoal` (`running_goal.dart`) proposes the
  achieved VDOT plus `nextGoalVdotStep = 1.0`, at the same distance, rounded
  up (10 s for 5 and 10 km, 1 min for half and marathon). About 1 % (fast
  runners) to 4 % (slow runners) off the race time, 2 to 3 % at a 4:30
  marathon. The owner confirms before any plan is built.
- **Evidence:** no source found for a realistic improvement step between
  two goals. Daniels' tables only convert between distances at one VDOT;
  they do not say how fast a runner improves. The number is a deliberately
  small heuristic.
- **Proposed change:** keep 1.0 until a source is found, or let the owner
  set the ambition (for example 0.5, 1.0, 1.5). The suggestion never
  overrides the +10 % weekly limit, deload weeks or the pain light (an amber
  or red light withholds it, owner decision 2026-12-20).
- **Impact:** one constant in `running_goal.dart`; suggestions only.

## OD-14: goal-based training paces

- **Current rule:** `PaceSource.goal` (`running_goal.dart`) can derive the
  training paces from the VDOT of the goal time. The default is
  `PaceSource.latestTest`. The old triathlon plan
  (`tool/reference/plan_generator/build.py`, line 152) says "race day: pace
  by your test values, not the wish target". That is race-day pacing, not a
  training-pace rule, so it is only an analogy.
  [`daniels-vdot.md`](daniels-vdot.md) does not cover goal-based training
  paces.
- **Evidence:** none for training at goal paces. Daniels sets training paces
  from current fitness (a recent race or test), not from a target.
- **Failure scenario:** the goal is faster than current fitness. Threshold
  and interval paces are then too fast for the runner today, which risks
  overreaching and injury, and the plan trusts a fitness the runner has not
  shown yet.
- **Decision (owner, 2026-12-20):** keep `PaceSource.goal` as an opt-in
  option; the default stays `latestTest`.
- **Impact:** only the pace source choice; no numbers change if it stays
  opt-in.

## OD-15: adapting the plan after a skipped run

- **Current rule (EIS-66):** a skipped run repeats on the next run day,
  or the plan carries on when the next session of the same kind (main
  after main, easy after easy) is at most 10 % longer than the longest
  planned run not logged as skipped in the last 30 days. The plan never
  raises volume to make up a run.
- **Evidence:** only the single-session spike (Frandsen 2025). That study
  measured distance in experienced runners; the code applies the 10 % to
  run time in a run/walk restart, an extrapolation as in OD-2. No source
  on how to resume after missed sessions. Repeating is a conservative
  choice of this app without a published source. The superseded plan
  (`build.py:106`) says the opposite: missed sessions are not made up and
  the plan continues. `mk.py` and `tool/reference/plan_generator/` are
  silent.
  [`weekly-volume.md`](weekly-volume.md)
- **Open:** how long a break must be before the plan steps back more than
  one session (for example after a week without runs); whether skipped
  sessions on a deload week should be handled differently; the strength
  and morning routine are not adapted. A longer break needs a source.
  The longest recent run counts every planned run not logged as skipped,
  not only runs logged as done, so an unlogged missed run makes carrying
  on easier. Fix: pass the dates of runs logged as done into
  `generateRunWalkPlan` and count only those.
- **Impact:** `generateRunWalkPlan` and callers only.

## Decisions of 2026-12-20 (EIS-64)

The owner asked for the conservative choice on the safety limits before the
plan is extended, so that longer plans do not copy the +44 % and +50 %
jumps. These are decisions made by the implementing agent on that brief.
Each can be vetoed: change the constants named in the entry.

### OD-1, OD-2, OD-11: decided (for everything after run 12)

- **Decision:** after run 12 the plan keeps all three limits:
  - OD-1/OD-11: the long run, and so the week, grows by at most **+10 %** a
    week (the project's stated limit, not the +30 % that Nielsen 2014 would
    allow).
  - OD-2: no run is more than **10 %** longer than the longest run done in
    the last 30 days (Frandsen 2025). Skipped runs do not count as done.
- **Why conservative:** the evidence for +10 % a week is weak (Buist 2008,
  Damsted 2018), but the evidence against a higher number is just as weak,
  and the owner starts from zero after a break, where injury rates are the
  highest (Videbaek 2015: 17.8 per 1000 h for novices). The owner prefers
  the safe side.
- **Exception, flagged:** runs 1 to 12 stay the `mk.py` tables, which break
  both limits (+44 % over the first weeks, +33 % and +50 % single runs).
  Changing them would change the golden test against `mk.py` and the run
  the owner is in the middle of. The limits are not applied to them. If the
  owner wants them applied, the tables need more, smaller steps; that is a
  separate change.
- **Where in code:** `maxWeeklyGrowth` (`run_walk_extension.dart`),
  `skipCarryOnPercent` (`run_walk_plan.dart`).
- **What it costs:** a plan is longer than the published ones. For the owner's
  28:00 5 km with 5 run days (Tue, Wed, Thu, Sat, Sun) from 15.12.2026, deload weeks included. The minimum depends on the run days: for 5 km it is 18 to 38 weeks over all 127 sets of run days:

| Plan | Weeks from zero | Long run |
| --- | --- | --- |
| NHS Couch to 5K | 9 | 30 min |
| Higdon Novice 1 half marathon | 12 (assumes 30 min of running already) | 10 mi |
| Higdon Novice 1 marathon | 18 (assumes a base) | 20 mi |
| eisn. 5 km | 25 | 37 min |
| eisn. 10 km | 36 | 74 min |
| eisn. half marathon | 42 | 118 min |
| eisn. marathon | 53 | 236 min |

  The NHS plan itself breaks +10 % a week by a wide margin (week 4 to 5: the
  longest run goes from 8 to 20 min). It is a public-health program, not a
  trial.
- **Weekly volume** in the extension is one long run plus easy runs of
  64 % of it, so in a plan without skipped runs a week grows by the same
  percent as the long run, at most 10 %. Every 7 days up to a run are also
  held to 10 % over the most done in any 7 days of the last 30, which is what
  keeps a week from jumping after skipped runs and at the handover. The
  handover costs weeks: the first extension week starts low enough to stay
  within the limits next to the reference weeks (about 3 weeks more for the
  owner's 5 km plan). The cap is checked on the rounded run times, so no
  calendar week after the handover passes +10 % over the last loading week
  (tested without an allowance). Details and what is tested: `plan-length.md`.

### OD-16: plan length, minimum, maximum and target date

- **Decision:** the minimum length for a distance is **derived** from the
  limits above: weeks before the 13th run, plus the loading weeks the long
  run needs to grow to at least 97 % of the peak at +10 % a week, rounded to what the runs
  really have (15 s steps), including the deload weeks (every 4th plan week,
  OD-3), plus 2 taper weeks. It is found on the progression the plan really
  generates, not by a formula. The
  minimum **always wins**: a plan is never shortened for a date. A target
  date that is too close is refused with the earliest possible date and the
  advice to choose a later date or a shorter distance. A start far ahead of
  the date is not a hold phase but a gentler build: the growth per week is
  spread over all weeks, so it is always at or below 10 %.
- **Maximum:** 2 x minimum, a **heuristic**. A longer plan is only gentler,
  not less safe, so the maximum is a usability limit. A target date later
  than the maximum is still accepted.
- **Peak long run:** distance share (100 %, 100 %, 76 %, 76 %) times the
  middle of the easy pace range. Secondary sources (Higdon), see
  `plan-length.md`.
- **Not done:** an actual race day session. The plan has its last runs in
  the taper and ends after the target date.
- **Where in code:** `plan_length.dart`, `PlanLengthLimits.maxWeeks`.

### OD-17: taper

- **Decision:** the last 2 weeks of a plan are tapered to 59 % and 40 % of
  the peak week (41 % and 60 % less), for every distance.
- **Evidence:** Bosquet 2007 (2 weeks, 41 to 60 %). Trained athletes only.
  The split is a heuristic of this app, and Higdon's marathon plan tapers
  for 3 weeks.
- **Where in code:** `taperShares`, `taperWeeks`.

### OD-3 follow-up: decided by the owner

On 2026-12-20 the owner decided to **keep the deload rule** after run 12:
every 4th plan week is lighter (80 % of the last loading week; the 80 % is
this app's choice, unsourced). The week after a deload grows from the last
loading week, so the weekly +10 % limit and the 30-day limits still hold.
The first and last loading week are never deload weeks. The minimum plan is
longer by about one week per deload. **Where in code:** `deloadEvery`,
`deloadShare`, `isDeloadExtensionWeek`. EIS-92 is closed with this.
