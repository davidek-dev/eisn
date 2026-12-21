# ADR 0003: Plan length, progression after run 12 and target date

- Status: accepted (the owner decided on deload weeks on 2026-12-20, EIS-92)
- Date: 2026-12-20
- Issue: EIS-64

## Context

The progression tables from `mk.py` hold 12 runs, so a plan ended after
about two weeks. The owner wants to restart the plan, choose its length, or
train towards a target date. Plan rules must stay science-based, and the
owner prefers the safe side. The `mk.py` tables break the weekly and the
single-run limits (OD-1, OD-2, OD-11).

## Decision

1. Keep the 12 reference runs as they are (an exception to the limits,
   flagged in OD-1 and OD-2).
2. After run 12 the plan is week-based: one long run on the last run day of
   the week, easy runs on the other run days. The long run grows evenly to
   the peak for the chosen distance and never by more than 10 % a week; no
   run is more than 10 % over the longest run of the last 30 days. Two taper
   weeks end the plan.
3. The minimum length for a distance is derived from these limits. It always
   has priority over a date; a date that is too close is refused with the
   earliest possible one. A long runway makes the build gentler.
4. A plan is a setup of run days, distance and last day. Restarting is
   starting a new setup from today, which avoids recounting past runs when
   the run days change.
5. The extension keeps the deload rule of `.claude/rules/domain.md`: every
   4th plan week is lighter (80 % of the last loading week) and the week
   after grows from the last loading week, so the weekly limit holds. The
   owner decided this on 2026-12-20; the plan is longer by about one week
   per deload. See OD-3 in `docs/sources/open-decisions.md`.
6. A plan stored before this change (run days and start only) still loads
   and gets the shortest 5 km plan.

## Consequences

- Plans are longer than the published beginner plans (5 km in 25 weeks
  against 9 for the NHS program). The owner can veto by changing
  `maxWeeklyGrowth`.
- The numbers that are heuristics are listed in
  `docs/sources/plan-length.md`.
- The day plan shape of the first 12 runs is unchanged, so the golden test
  against `mk.py` stays.
- The owner's running plan (stored with the interim goal) now continues
  after 31.12.2026 instead of ending; the first 12 runs are unchanged, so
  nothing in the past moves.
- A continuous run is shown as minutes on the today view, a small
  presentation change.
