# CLAUDE.md

Context for AI coding agents working in this repository.

## Project

eisn. is a personal training hub for running and strength, built with
Flutter for Android (Pixel 9 Pro) and later iOS. Owner: David Lech Zeplin.
Issues are tracked in Linear, team `eisn`, keys `EIS-n`.

## Rules

- English everywhere: code, comments, commits, docs, UI strings.
- User-facing strings go into `lib/l10n/app_en.arb`. Never hardcode them.
- The product name is always written `eisn.` (lowercase, trailing dot).
  Section names are lowercase: plan, run, strength, sleep, body.
- Domain code under `features/*/domain/` is pure Dart. No Flutter imports.
- Use design tokens from `lib/core/design/tokens.dart`. No magic numbers
  for spacing, radius, font size or color.
- No paid APIs, no backend. See `docs/adr/0001-on-device-first.md`.
- Never commit health data, progress photos, keystores or API keys.
- Default branch is `main`. Branch names come from Linear
  (`<slug>-eis-<n>`). Commits follow Conventional Commits and mention the
  issue key, for example `feat(plan): today view (EIS-11)`.

## Commands

```
flutter pub get
flutter gen-l10n
flutter analyze
flutter test
flutter run
```

## Where things are

- Architecture and package choices: `docs/ARCHITECTURE.md`
- Decisions: `docs/adr/`
- README banner generator: `tool/brand/banner.py`
