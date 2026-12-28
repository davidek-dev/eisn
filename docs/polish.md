# Polish pick list

Small findings from reviews that do not deserve a ticket. Collected on
2026-12-28 from 31 closed Linear issues. The full text is still in Linear
under the key in brackets.

How to use it: when you already work in an area, fix what is quick and
delete the line. Never work through this list for its own sake, and do not
add to it from reviews (see "Tickets" in `CLAUDE.md`).

## Plan

- Midnight timer is not reset on resume the same day, so the today view can
  show yesterday for a while after midnight (EIS-52)
- Plan setup reads today once; a screen left open past midnight starts the
  plan on yesterday. A stored end date is not checked on load (EIS-98)
- Earliest target date is a Monday, which leaves the last taper week
  without runs (EIS-99)
- Deload badge can be wrong with one run day a week or after a repeated
  skip; the morning routine ignores the deload weeks of the plan. Tests for
  `growthSteps` and friends are missing (EIS-101)
- Today and week view use different rules for which run logs the planned
  run; share one helper (EIS-79, do it with EIS-67)
- Unticking a done run stores "skipped"; decide if it should mean "not
  logged yet" (EIS-80)
- Weeks before a new plan starts read "before start" although an older plan
  ran there (EIS-74)
- Hint when more than 3-4 run days are picked, needs a source (EIS-73)
- Failed save reverts the checkbox without a message (EIS-68)
- `interimPlanSettings` comment is stale (EIS-100, do it with EIS-91)
- Goal paces: guard for tiny results, one shared name for "withhold
  progression". The UI to set a goal and store race results is still
  missing; that one is a real feature (EIS-83)
- Marathon pace sticks at the 600 min cap for a very slow 5 km (EIS-35)

## Run

- Count dropped GPS fixes so the screen can say "no GPS"; handle the end of
  the position stream; detect permission denied for good (EIS-110)
- Drift at long stops adds a few metres; compare with a real track first
  (EIS-93)
- Spike filter edge cases and tests (EIS-97)
- Cool-down has no own label; planned time can differ by 30 s (EIS-114)

## Data and health

- Backup export and import run on the UI thread and can freeze it with a
  year of routes (EIS-116)
- Backup rules test should parse the XML properly (EIS-115)
- Ignore a second tap on "connect" to Health Connect. A privacy screen and
  a public privacy policy are required before a Play Store release (EIS-77)
- HealthKit setup when iOS starts (EIS-76)

## Design, fold into the design pass (EIS-103)

- Navigation bar: tint icons by real pill overlap, test light mode (EIS-43)
- Set `onSecondary` and `onTertiary` on purpose (EIS-56)
- iOS 18 icon variants, splash size on API 21-22 (EIS-58)
- Shell: selected tab test, exhaustive switch on `Section` (EIS-60)
- Components: disabled checked row keeps the accent, group backdrop
  filters, one ticker for skeletons, reduced motion tests (EIS-61)
- Theme setting: retry after a failed read, a failed save can undo a newer
  choice (EIS-71)

## Tests, CI, docs

- Router test drags a fixed offset (EIS-81)
- Time zone guard should run whenever `CI` is set (EIS-53)
- Bump `actions/checkout` (EIS-49)
- Exercise loader: name the bad key, one message format (EIS-48)
- Sources: citation details (EIS-54)
