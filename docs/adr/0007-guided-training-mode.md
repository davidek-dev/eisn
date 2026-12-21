# ADR 0007: Guided training mode shares the interval timer

- Status: accepted
- Date: 2026-12-21
- Issue: EIS-21

## Context

"Start training" walks the user through a session one step at a time:
the morning routine and the strength exercises after a run now, run/walk
and more later. The run session (EIS-84) already has a timer core,
`IntervalPlan`.

## Decision

- **One timer core.** The timed steps of a guided session are an
  `IntervalPlan`: work is `run`, rest and lead-in are `walk`. The only
  change to the run code is a new `IntervalPlan.startOf(index)`. The
  cues are the ones of EIS-86 (`Cue.run`, `Cue.walk`, `Cue.finish`), so
  the guided mode and the run sound the same.
- **Counted sets end on a tap.** A set with reps (cat-cow, dead bug) has
  no clock: the user taps done. The reference plan gives no tempo, and
  inventing one would be an unsourced plan rule. Holds and rests, which
  have seconds in the plan, run against the clock and move on by
  themselves.
- **Active time in `ActiveClock`** (`lib/features/run/domain`): the part
  of the run session's pause logic that the guided session needs, as its
  own class. The run session keeps its own copy until it adopts the class
  after EIS-102 has merged.
- **Time is read from the clock on every tick,** not counted. After the
  phone slept, the session lands on the current step and plays one cue,
  not one per skipped step.
- **The log is the existing log.** The summary shows the figures and the
  existing `TrainingLogForm`. Saving goes through
  `TodayViewModel.saveGuidedSession`: one session row per kind and title
  per day (a second run updates it), the log, and a tick for each
  exercise that was done in full.
- **Screen on: `wakelock_plus`,** the maintained plugin of the Flutter
  community for this, behind a small `ScreenAwake` interface. Flutter
  itself has no API for it.
- **Pacing choices that are not training rules and have no source:** the
  5 s lead-in before a hold (`guidedGetReadyDuration`), a rest only
  where the plan names `restSeconds`, left before right. They do not
  change a dose.

## Consequences

- With the screen locked, the cues depend on the app process staying
  alive. The run has a foreground service for that, the guided mode does
  not yet (follow-up). Checked on the Pixel, see the PR.
- A later exercise demo figure goes into the `figure` slot of
  `GuidedStepView`.
