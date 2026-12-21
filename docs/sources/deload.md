# Deload rhythm and reduced weeks

Status: researched 2026-12-19 (EIS-39).

## The rule in this repo

- `DELOAD = {4, 8, 12, 16, 20, 24}` in
  `tool/reference/plan_generator/sessions.py`, ported as `deloadWeeks` in
  `lib/features/plan/domain/plan_week.dart`.
- Reduced weeks: `w in DELOAD or w >= 28` (taper and race week, weeks 28
  and 29), ported as `isReducedWeek`.
- In a reduced week the morning routine loses one set per exercise
  (`morning_routine.dart`), and gym, swim and bike sessions are shorter in
  the reference.
- `.claude/rules/domain.md` lists "deload every 4th week" as a safety
  limit.

## Where the rule comes from

The deload set lives in `sessions.py`, which serves the **superseded
triathlon plan** (`gen.py`). `mk.py`, the current plan, spans only 14 days
and has no deload week. The rhythm is therefore inherited, not chosen for
the current run plan.

## What the sources say

1. **Bell L, Strafford BW, Coleman M, Androulakis Korakakis P, Nolan D.**
   "Integrating Deloading into Strength and Physique Sports Training
   Programmes: An International Delphi Consensus Approach." *Sports Med
   Open* 9(1):87, 2023.
   doi:[10.1186/s40798-023-00633-0](https://doi.org/10.1186/s40798-023-00633-0)
   - Calls deloading "ubiquitous yet under-researched" and states that how
     to integrate it "is unknown". Consensus of 21 to 34 coaches, i.e.
     expert opinion.
   - Consensus definition: a period of reduced training stress designed to
     mitigate fatigue, promote recovery and enhance preparedness.
   - I read the abstract only (the PMC full text was behind a bot check).
     I did not find a recommended frequency in what I read.
2. **Coleman M, Burke R, Augustin F, et al.** "Gaining more from doing
   less? The effects of a one-week deload period during supervised
   resistance training on muscular adaptations." *PeerJ* 12:e16777, 2024.
   doi:[10.7717/peerj.16777](https://doi.org/10.7717/peerj.16777)
   - RCT, 39 trained adults, 9 weeks. One week off at the midpoint gave no
     difference in hypertrophy, power or local endurance, and slightly less
     strength gain than training straight through.
   - Strength training only; not about running injury.
3. **Bosquet L, Montpetit J, Arvisais D, Mujika I.** "Effects of tapering
   on performance: a meta-analysis." *Med Sci Sports Exerc*
   39(8):1358-1365, 2007.
   doi:[10.1249/mss.0b013e31806010e0](https://doi.org/10.1249/mss.0b013e31806010e0)
   - 27 studies. Best strategy: a 2-week taper with training volume
     reduced by 41-60 %, intensity and frequency kept.
   - Matches the **length** of the reference taper (weeks 28 and 29). The
     reference reduces mostly by one set or a shorter session, which was
     not checked against the 41-60 % volume figure.

No peer-reviewed source was found that supports **every 4th week**
specifically for runners. A 3:1 loading rhythm is common in coaching
texts, but I did not read one that I can cite here, so it stays
unsourced.

## Assessment

- Deload weeks as such are plausible and match the Delphi definition.
- The fixed 3:1 rhythm is unsourced coaching practice and comes from the
  superseded plan.
- The taper length (2 weeks) agrees with Bosquet 2007. The amount of
  reduction was not verified.

## Agreement with code

| Item | Code | Agrees? |
| --- | --- | --- |
| Deload every 4th week up to 24 | `deloadWeeks` | no source found, see OD-3 |
| Reduced from week 28 | `isReducedWeek` | taper length yes; amount not checked |
| Dart port vs `sessions.py` | identical sets | yes |
