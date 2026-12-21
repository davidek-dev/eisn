# ADR 0003: Run tracking with foreground location only

- Status: accepted
- Date: 2026-12-21
- Issue: EIS-85

## Context

A run needs GPS fixes about once per second, also while the screen is off.
Location is health data (ADR 0001): it must stay on the phone and the
owner must be able to delete it.

## Decision

- **Foreground location only.** A run starts with the app on screen.
  `ACCESS_FINE_LOCATION` (plus `ACCESS_COARSE_LOCATION`, which Android 12
  and later need in the dialog) and a foreground service of type
  `location` keep it alive. `ACCESS_BACKGROUND_LOCATION` is never
  requested.
- **Package: `geolocator`.** One package gives the permission calls, the
  fix stream and the foreground service with its ongoing notification
  (`ForegroundNotificationConfig`). Alternatives (`location`, a separate
  background-service package) need two packages for the same result. It
  builds with this project's AGP 9 and Kotlin 2.4. Fixes are requested
  every second, because the spike filter of the run session assumes dense
  fixes.
- **Storage in drift.** `run_records` (summary) and `run_route_points`
  (one row per fix, `timeMs` in UTC milliseconds). Rows rather than a blob
  make a route viewer and stats queries simple. The full route is kept;
  only the owner deletes a route, which keeps the summary
  (`routeDeletedAt`). Nothing is deleted automatically.
- **One clock.** A fix enters the session with its platform timestamp as
  `now`; ticks use the wall clock. Fixes more than 30 s away from the
  wall clock are dropped.
- **Notifications.** The foreground notification is the visible sign that
  tracking is on. Android 13 and later hide it until `POST_NOTIFICATIONS`
  is granted, so the permission flow asks for it too. A refusal does not
  stop a run.

## Consequences

- The run screen (EIS-102) must be open to start a run.
- A run is stored when it finishes. Until a checkpoint is written during
  the run, killing the app mid-run loses it (follow-up).
- Location never appears in logs, errors or test fixtures with real
  coordinates.
