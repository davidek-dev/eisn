# CLAUDE.md

eisn. is a personal training hub for running and strength. Flutter, Android
first (Pixel 9 Pro), iOS later. Owner: David Lech Zeplin. Issues live in
Linear, team `eisn`, keys `EIS-n`.

## Non-negotiable

- Never commit health data, progress photos, keystores, `key.properties`,
  `.env` files or API keys.
- No paid APIs and no backend (`docs/adr/0001-on-device-first.md`).
- Ask before deleting files or rewriting git history.
- Default branch is `main`, never `master`.

## Conventions

- English everywhere: code, comments, commits, docs, UI strings.
- Product name is always `eisn.` (lowercase, trailing dot). Sections are
  lowercase: plan, run, strength, sleep, body.
- Branch names come from Linear (`<slug>-eis-<n>`). Commits follow
  Conventional Commits with the issue key: `feat(plan): today view (EIS-11)`.
- Area rules load automatically from `.claude/rules/` when you touch
  matching files. Do not repeat them here.

## Tickets

- A ticket is for a real feature or a risky bug: lost data, wrong training
  advice, a privacy leak, or changes outside the app. Nothing else.
- Small things get fixed on the spot or dropped. No "polish after review"
  tickets. `docs/polish.md` is a pick list for when you are already
  working in an area, not a backlog.
- At most about 10 active issues (Todo, In Progress, In Review). Ideas
  stay in Backlog. To start something new, finish or move something first.
- Design work is one open brief, not many small tickets: a goal, the
  references in `docs/design/references.md`, then screenshots and owner
  feedback. Try bold options before polishing one.

## Commands

```
flutter pub get
flutter gen-l10n
flutter analyze
flutter test --reporter failures-only
```

Prefer the Dart MCP server tools (analyze, run tests, hot reload) over
shell commands when they are available.

## Where things are

- Architecture and package choices: `docs/ARCHITECTURE.md`
- Decisions: `docs/adr/` (0001 on-device first, 0002 Riverpod 3 with MVVM)
- Facts and sources (training science, plan rules): `docs/sources/`
- Visual references and design inspiration: `docs/design/references.md`
- Original plan logic to port: `tool/reference/plan_generator/`
- Agents: `.claude/agents/` (explorer, implementer, reviewer)
- Workflow for one Linear issue: `/work-issue EIS-n`
