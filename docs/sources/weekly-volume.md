# Weekly volume limit (+10 % rule)

Status: researched 2026-12-19 (EIS-39). Sources read at abstract level
unless noted.

## The rule in this repo

- `.claude/rules/domain.md`, `README.md` and `.claude/agents/reviewer.md`
  state a safety limit of "max +10 % weekly volume".
- The limit is **not implemented** in Dart or in the Python reference. No
  code checks it. It is a documented rule only.
- `README.md` already calls it "common coaching practice, treated as a
  safety limit, not as a law".

## What the current plan (`mk.py`) does

`mk.py` covers 14 days (18.11. to 01.12.2026). ISO weeks cut this into
partial weeks, so compare two rolling 7-day windows:

| Window | Run minutes | Time in the run/walk block (run + walk) |
| --- | --- | --- |
| 18.11. to 24.11. | 42.0 | 118.0 |
| 25.11. to 01.12. | 60.5 | 132.5 |
| Change | **+44 %** | **+12 %** |

Warm-up walk, cool-down walk and the 5 min follow-up are the same every
day and are left out.

Single sessions (run minutes of the main runs, which hold the longest run
so far): 6, 8, 12, 12, 12, 14. The step from 8 to 12 min is +50 % over
the longest previous session; 8 is +33 %, 14 is +17 %.

## What the sources say

1. **Buist I, Bredeweg SW, van Mechelen W, Lemmink KA, Pepping GJ,
   Diercks RL.** "No effect of a graded training program on the number of
   running-related injuries in novice runners: a randomized controlled
   trial." *Am J Sports Med* 36(1):33-39, 2008.
   doi:[10.1177/0363546507307505](https://doi.org/10.1177/0363546507307505)
   - RCT (GRONORUN), 532 novice runners. A 13-week program built on the
     10 % rule versus a standard 8-week program.
   - Injury incidence 20.8 % (graded) vs 20.3 % (standard), P = .90. The
     10 % program did not prevent injuries.
2. **Nielsen RO, Parner ET, Nohr EA, Sørensen H, Lind M, Rasmussen S.**
   "Excessive progression in weekly running distance and risk of
   running-related injuries: an association which varies according to
   type of injury." *J Orthop Sports Phys Ther* 44(10):739-747, 2014.
   doi:[10.2519/jospt.2014.5164](https://doi.org/10.2519/jospt.2014.5164)
   - Cohort, 874 novice runners with GPS watches. Groups: < 10 % or
     regression, 10-30 %, > 30 % weekly distance progression.
   - No significant difference in overall injury rate. For
     "distance-related" injuries, > 30 % vs < 10 %: HR 1.59
     (95 % CI 0.96-2.66, P = .07).
   - Abstract conclusion: "novice runners may be well advised to
     progress their weekly distances by less than 30% per week over a
     2-week period." The authors call the study exploratory.
3. **Damsted C, Glad S, Nielsen RO, Sørensen H, Malisoux L.** "Is there
   evidence for an association between changes in training load and
   running-related injuries? A systematic review." *Int J Sports Phys
   Ther* 13(6):931-942, 2018.
   doi:[10.26603/ijspt20180931](https://doi.org/10.26603/ijspt20180931)
   - Four studies met the criteria. Conclusion: "very limited evidence"
     that a sudden change in training load is associated with injury. No
     difference between a 10 % and a 24 % average weekly increase
     (HR 0.8, 95 % CI 0.6-1.3).
4. **Frandsen JSB, Hulme A, Parner ET, et al.** "How much running is too
   much? Identifying high-risk running sessions in a 5200-person cohort
   study." *Br J Sports Med* 59(17), 2025.
   doi:[10.1136/bjsports-2024-109380](https://doi.org/10.1136/bjsports-2024-109380)
   (read on [PMC12421110](https://pmc.ncbi.nlm.nih.gov/articles/PMC12421110))
   - 5205 adult runners, 588 071 sessions, 18 months, Garmin data.
     Median running experience 9.5 years, so mostly not beginners.
   - A single session more than 10 % longer (distance) than the longest
     run of the previous 30 days was associated with more overuse
     injuries (HRR 1.52 to 2.28 across spike sizes).
   - The week-to-week ratio showed **no** relationship with injury. The
     acute:chronic workload ratio showed an inverse dose-response.
5. **Impellizzeri FM, Tenan MS, Kempton T, Novak A, Coutts AJ.**
   "Acute:Chronic Workload Ratio: Conceptual Issues and Fundamental
   Pitfalls." *Int J Sports Physiol Perform* 15(6):907-913, 2020.
   doi:[10.1123/ijspp.2019-0864](https://doi.org/10.1123/ijspp.2019-0864)
   - No evidence supports using ACWR in training-load systems or for
     recommendations aimed at reducing injury risk. Relevant if anyone
     proposes ACWR as the replacement rule.
6. **Videbæk S, Bueno AM, Nielsen RO, Rasmussen S.** "Incidence of
   running-related injuries per 1000 h of running in different types of
   runners: a systematic review and meta-analysis." *Sports Med*
   45(7):1017-1026, 2015.
   doi:[10.1007/s40279-015-0333-8](https://doi.org/10.1007/s40279-015-0333-8)
   - Novice runners: 17.8 injuries per 1000 h; recreational runners: 7.7.
     Supports keeping some limit for beginners even though the exact
     number is weakly supported.

## Assessment

- The **+10 % weekly** number has no direct support. The one RCT built on
  it found no effect, and the newest large cohort found no link between
  week-to-week ratio and injury.
- The best current signal is a **single-session** limit: no run more than
  about 10 % longer than the longest run of the last 30 days (Frandsen
  2025). That cohort was experienced runners and measured distance, not
  run/walk minutes, so applying it to a run/walk restart is extrapolation.
- `mk.py` breaks both the documented +10 % weekly rule (+44 % run minutes)
  and the single-session 10 % threshold (+33 %, +50 %). It stays under the
  30 % weekly signal only for total time in the block (+12 %).

## After a skipped run (EIS-66)

The owner can skip a run. The plan then chooses between three options.
Only two are used.

- **Raise the volume to make up the run: never.** No source supports
  making up a missed session. It would add a larger session on top of the
  plan, which is the spike Frandsen 2025 links to overuse injuries, and it
  would break the +10 % weekly limit (OD-11) on top of that.
- **Repeat the skipped session on the next run day** (every later run
  moves back by one run). This is the default. A skipped run was not
  done, so counting it as done would let the plan jump ahead of what the
  body has actually carried. Repeating is a conservative choice of this
  app. No published source or trial supports it, and neither `mk.py` nor
  `tool/reference/plan_generator/` says anything about missed sessions.
  The superseded plan (`build.py:106`, from `gen.py`) reads the other way:
  "Verpasste Einheiten werden nicht nachgeholt. Der Plan läuft einfach
  weiter." (missed sessions are not made up, the plan just continues).
  That rule is a contrary reading of "never make up a run"; it does not
  say whether to repeat or to move on.
- **Carry on unchanged**, only when the next session of the same kind as
  the skipped run (the next main run after a skipped main run, the next
  easy run after a skipped easy run) is at most 10 % longer (run time)
  than the longest planned run not logged as skipped in the last 30 days.
  Main and easy runs alternate, so comparing with the other kind would let
  a short easy run wave through a main run that is a big jump over the
  longest run. This is the single-session threshold of Frandsen 2025
  (OD-2), applied to the decision instead of enforced on the whole plan.
  With no such run in the last 30 days there is nothing to compare with,
  so the session is repeated.

The 10 % and 30 days are the numbers of Frandsen 2025 (distance in
experienced runners, here applied to run time in a run/walk restart, an
extrapolation as in OD-2). Neither OD-1 nor OD-2 is enforced on the plan
itself: only the decision after a skip uses the threshold. Because the
reference tables themselves step up by more than 10 % (+33 %, +50 %),
the two kinds behave differently with the default tables. A skipped easy
run nearly always carries on (5 of 6), because the longest recent run is a
main run and the next easy run is shorter than it. This adds no spike: the
next main run is the same whether the easy run repeats or not. A skipped
main run carries on only where the next main run is as long as the last
one (720 s then 720 s); otherwise it repeats.

Caveat: "not logged as skipped" is not "done". A planned run the owner
never logged still counts as run, so an unlogged missed run can make
carrying on easier than the log supports (OD-15).

Code: `generateRunWalkPlan(skipped: ...)` in `run_walk_plan.dart`.

## After run 12 (EIS-64)

The progression after the 12 runs of `mk.py` keeps both limits: the long run
grows by at most 10 % a week, no run is more than 10 % over the longest run
of the last 30 days, and every 7 days up to a run are at most 10 % over the
most done in any 7 days of the last 30. See `plan-length.md` and OD-1, OD-2, OD-11
in `open-decisions.md`. The skip rules above apply to the 12 reference runs;
in the extension a skipped run is not made up and not counted as done, and
later runs are held to 10 % over the longest run done.

## Agreement with code

| Item | Code | Agrees? |
| --- | --- | --- |
| +10 % weekly cap | not implemented anywhere | n/a, documented rule only |
| `mk.py` progression | +44 % run minutes week over week | no, see open decision OD-1 |
| Single-session spikes | 8 to 12 min run (+50 %) | no, see OD-2 |

Proposed changes are in [`open-decisions.md`](open-decisions.md).
