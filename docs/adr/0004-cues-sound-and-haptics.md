# ADR 0004: Cues with a synthesised bell and the phone's vibrator

- Status: accepted
- Date: 2026-12-21
- Issue: EIS-86

## Context

Run/walk switches (and later the steps of the guided training mode,
EIS-21) must reach the user with the screen off and the phone in a
pocket, without stopping music or podcasts.

## Decision

- **A small `CueService`** (`lib/features/cues`) with an interface, a
  device implementation and a fake for tests. It is not tied to the run
  screen. `cueForRunEvent` maps run events to cues; the guided mode calls
  `play` directly.
- **Sound: `audioplayers`.** Android audio context: content type
  sonification, usage assistance sonification, transient focus that may
  duck. Other apps get quieter for the bell and resume; the bell is not
  treated as media. Playback uses the foreground service of the run to
  stay alive with the screen off.
- **Haptics: `vibration`.** Flutter's `HapticFeedback` goes through the
  view and does nothing with the screen off. `vibration` uses the phone's
  vibrator (always the alarm usage, so it also buzzes in silent and Do Not
  Disturb mode, which suits a cue in a pocket) with timed patterns (run two short, walk one long, finish
  three rising).
- **Sounds are synthesised** by `tool/sounds/generate_cues.py`, encoded as
  AAC (`.m4a`, plays on Android and iOS). No third party material, no
  licence to track. Since 2026-12-29 a pure kalimba with a short ring
  ("glass", chosen by the owner) instead of the plain bell; two more sets
  (electric piano, marimba) can be generated from the same tunes.
- **Six cues:** run, walk, finish, the 3-2-1 before the start, a kilometre
  (only on runs without run/walk switches) and a new goal.
- **Settings** `cues.sound` and `cues.haptics` live in `app_settings`
  (ADR 0001), both on by default.
- **Voice announcements (TTS) are not in this change.** They need a
  speech package, language handling and their own focus behaviour. They
  are a follow-up issue; the settings model has room for a third channel.

## Consequences

- Reduced motion does not apply: cues carry no motion. Users who want
  silence switch both channels off.
- Focus ducking and the screen-off behaviour cannot be unit tested and
  are checked on the Pixel (see the PR checklist).
