<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/assets/banner-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset="docs/assets/banner-light.svg">
  <img alt="eisn." src="docs/assets/banner-dark.svg" width="100%">
</picture>

<br>
<br>

**A personal training hub for running and strength.**<br>
Exact sessions for every day, data from the apps you already use, and an AI coach that runs on your phone.

<br>

[![ci](https://img.shields.io/github/actions/workflow/status/davidek-dev/eisn/ci.yml?branch=main&style=flat-square&label=ci&labelColor=0A0A0B)](https://github.com/davidek-dev/eisn/actions/workflows/ci.yml)
![Flutter](https://img.shields.io/badge/flutter-stable-0A0A0B?style=flat-square&logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/dart-3-0A0A0B?style=flat-square&logo=dart&logoColor=white)
![Platform](https://img.shields.io/badge/platform-android%20%7C%20ios-0A0A0B?style=flat-square)
![Status](https://img.shields.io/badge/status-pre--alpha-CB2F43?style=flat-square&labelColor=0A0A0B)
![Cost](https://img.shields.io/badge/running%20cost-0%20%E2%82%AC-CB2F43?style=flat-square&labelColor=0A0A0B)

[Why](#why) · [Features](#features) · [Principles](#principles) · [Architecture](#architecture) · [AI](#ai-on-the-device) · [Training science](#training-science) · [Getting started](#getting-started) · [Roadmap](#roadmap)

</div>

<br>

> [!NOTE]
> eisn. is in early development. The repository is public so the code can be read and reviewed. Screenshots follow with v0.1.

## Why

Training data is spread across many apps. Runs sit in Strava, lifts in Hevy, weight on a smart scale, sleep on a watch, and the plan itself lives in a PDF. None of them knows about the others, so none of them can say whether today should be easy or hard.

eisn. brings these together in one place and turns them into a plan with exact numbers for every day: how many intervals, how long, how fast, how many sets. It adapts when a session is missed or something hurts, and it explains why.

It is built for one athlete first, going from zero endurance training to an IRONMAN in 2028, and designed so it could work for others later.

The name is the German word for iron, written the way it is spoken in the north.

## Features

| Section | What it does | Version |
| --- | --- | --- |
| **plan** | Today and week view with exact values per session, deload weeks, test sessions and checkpoints | v0.1 |
| **plan** | Training log with feel, sleep, notes and a pain traffic light | v0.1 |
| **strength** | Exercise library for mobility, core and stability with cues and dosage | v0.1 |
| **plan** | Health Connect import (runs from Strava, weight from Withings, sleep and heart rate), compliance per week | v0.2 |
| **strength** | Strength workouts from Hevy | v0.2 |
| **plan** | Google Calendar sync that blocks planned sessions | v0.2 |
| **run** | GPS tracking with audio and haptic cues for run/walk intervals | v0.3 |
| **strength** | Live workout player with timer and exercise animations | v0.3 |
| **plan** | Rule engine that adapts the plan to missed sessions, pain and load | v0.3 |
| **body** | Pose-guided progress photos with ghost overlay, timelapse and morph | v0.4 |
| **all** | On-device AI coach with voice logging and guarded tool calls | ongoing |

## Principles

**Exact over vague.** "Easy run" is not a plan. "8 x 90 s run, 120 s walk, conversational pace" is.

**Rules before models.** A deterministic rule engine owns every training decision. The AI proposes changes, the rules check them, the user confirms.

**On-device first.** No backend and no paid APIs. Data stays on the phone and models run on the phone. The running cost is zero.

**Private by default.** Health data and photos never leave the device unless the user exports them. Progress photos are encrypted and excluded from backups.

**Built on evidence.** Paces, progressions and load limits come from published training science, listed [below](#training-science).

## Architecture

```mermaid
flowchart LR
    subgraph sources["sources"]
        strava["Strava"]
        withings["Withings"]
        watch["Pixel Watch"]
        hevy["Hevy"]
    end

    hc["Health Connect"]

    subgraph app["eisn."]
        direction TB
        ui["plan · run · strength · sleep · body"]
        engine["plan engine<br/>rule engine<br/>pace model"]
        db[("local database")]
        ai["on-device AI"]
    end

    cal["Google Calendar"]
    mcp["MCP server"]
    claude["Claude"]

    strava & withings & watch --> hc --> db
    hevy --> db
    db <--> engine <--> ui
    ai -- "proposals" --> engine
    engine --> cal
    db --> mcp --> claude
```

The domain layer (plan engine, rule engine, pace model) is pure Dart with no Flutter dependency, so it runs the same in the app, in tests and in the MCP server. Details and package choices are in [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md), decisions in [`docs/adr/`](docs/adr/).

## AI on the device

| Feature | Runs on | Purpose | Status |
| --- | --- | --- | --- |
| Local LLM | phone (Gemma via LiteRT or Gemini Nano) | answers questions about the plan and the data | spike |
| Retrieval | phone (embeddings + local vector store) | grounds answers in the user's own logs and exercises | planned |
| Tool calling | phone | reads the plan, proposes changes, logs sessions | planned |
| Guardrails | phone (rule engine) | rejects changes that break load or pain rules | planned |
| Voice logging | phone (speech-to-text) | "felt good, left calf a bit tight" becomes a log entry | planned |
| MCP server | laptop | lets Claude review training under the user's own subscription | planned |
| Evals | CI | golden set of situations, scored against the rule engine and an LLM judge | planned |
| Research | offline | fitness-fatigue model as an RL environment, PPO policy compared with the rules | research |

The model never writes to the plan directly:

```mermaid
sequenceDiagram
    actor U as user
    participant L as local LLM
    participant R as rule engine

    U->>L: my knee hurts, what now?
    L->>R: propose change
    R-->>R: pain light, +10 % rule, deload
    R->>U: proposal with reason
    U->>R: confirm
```

## Training science

The plan engine encodes established methods. Where the evidence is mixed, the more conservative option wins.

| Method | Used for | Source |
| --- | --- | --- |
| Run/walk progression | first weeks from zero to continuous running | Galloway, *The Run-Walk-Run Method*, Meyer & Meyer, 2016 |
| VDOT pace model | easy, threshold, interval and repetition paces from a 5 km test | Daniels, *Daniels' Running Formula*, 4th ed., Human Kinetics, 2021 |
| Polarized intensity | about 80 % of training easy, 20 % hard | Seiler, *Int J Sports Physiol Perform* 5(3), 2010 |
| Fitness-fatigue model | modelling load and recovery, research track | Banister et al., *Aust J Sports Med* 7, 1975 |
| Load limits | max +10 % weekly volume, deload every 4th week | common coaching practice, treated as a safety limit, not as a law |

> [!IMPORTANT]
> eisn. is not a medical device. It does not replace advice from a doctor or physiotherapist.

## Tech stack

| Layer | Technology |
| --- | --- |
| App | Flutter, Dart 3, Material 3 with a custom design system |
| State and data | Riverpod 3 (MVVM), Drift (SQLite) |
| Health data | Health Connect |
| AI | LiteRT / flutter_gemma, ML Kit (pose detection, GenAI) |
| Localization | `gen-l10n`, English default |
| Quality | `flutter analyze` with strict inference, unit and widget tests, GitHub Actions |
| Tracking | Linear |

## Getting started

Requirements: Flutter (stable, 3.50.2 or newer), Android Studio with an Android SDK, a device or emulator.

```bash
git clone https://github.com/davidek-dev/eisn.git
cd eisn

# first checkout only: generate the platform folders
flutter create . --org dev.davidek --project-name eisn --platforms android,ios

flutter pub get
flutter gen-l10n
flutter run
```

Checks that CI runs on every push:

```bash
flutter analyze
flutter test
```

Regenerate the README banner:

```bash
pip install cairocffi
python tool/brand/banner.py
```

## Project structure

```
lib/
├── app.dart                 app root, theme, localization
├── core/design/             tokens, theme, wordmark
├── features/
│   ├── plan/                plan engine, today and week view
│   ├── run/                 GPS tracking
│   ├── strength/            exercise library, live workouts
│   ├── sleep/
│   ├── body/                progress photos
│   └── shell/               navigation
└── l10n/                    strings (ARB)
test/                        mirrors lib/
tool/                        scripts outside the app
docs/                        architecture, ADRs, assets
```

## Design

The interface uses thin type with generous spacing, a coral accent with two graphics-only companion colors (Sanzo Wada combination 332) and dot-matrix accents for numbers. Sizes follow the golden ratio: the type scale grows by 1.618 per step and spacing follows the Fibonacci sequence (3, 5, 8, 13, 21, 34, 55, 89). All values live in [`lib/core/design/tokens.dart`](lib/core/design/tokens.dart).

## Roadmap

- [ ] **v0.1 Foundation** - design system, plan engine, today view, training log, exercise library
- [ ] **v0.2 Health data** - Health Connect, Hevy, Google Calendar
- [ ] **v0.3 Live training** - GPS tracking, live workouts, rule engine
- [ ] **v0.4 Body progress** - pose-guided photos, timelapse, morph
- [ ] **AI layer** - local LLM, retrieval, guarded tool calls, voice, MCP server, evals

## Privacy

- No account, no backend, no analytics.
- All data is stored in the app's private storage.
- Strava data is read through Health Connect only. It is never passed to the Strava API or to AI models outside the device.
- Progress photos are encrypted at rest and never included in exports or the MCP server.

## Working with AI agents

The repository is set up so coding agents work from the same facts with as little context as possible.

| Piece | Where | What it does |
| --- | --- | --- |
| Project memory | [`CLAUDE.md`](CLAUDE.md) | short, only non-negotiables and conventions |
| Path-scoped rules | [`.claude/rules/`](.claude/rules/) | load only when matching files are touched (domain, UI, l10n, hot reload) |
| Agents | [`.claude/agents/`](.claude/agents/) | `explorer` (read-only search), `implementer` (one issue, tests first), `reviewer` (independent check, risk-scored findings) |
| Workflow | [`.claude/skills/work-issue/`](.claude/skills/work-issue/SKILL.md) | `/work-issue EIS-n`: Linear issue to pull request |
| Sources of truth | [`docs/sources/`](docs/sources/), [`tool/reference/`](tool/reference/) | training science and the original plan logic, as text instead of PDFs |
| Flutter tooling | official Dart and Flutter plugin | Dart MCP server (analyzer, tests, hot reload) and official Flutter skills |

Set up the official plugin once per machine:

```bash
claude plugin install dart-and-flutter@anthropic-plugin-directory
```

## Development

- Default branch: `main`. Branch names come from Linear (`<slug>-eis-<n>`).
- Commits follow [Conventional Commits](https://www.conventionalcommits.org) and reference the issue: `feat(plan): today view (EIS-11)`.
- Every user-facing string lives in `lib/l10n/app_en.arb`.
- Domain code is pure Dart and fully unit tested.

## License

Copyright (c) 2026 David Lech Zeplin. All rights reserved.

The source code is public for reading and review only. It may not be copied, modified or used without written permission. See [LICENSE](LICENSE).

<br>

<div align="center">
<sub>built in hamburg by <a href="https://github.com/davidek-dev">david lech zeplin</a></sub>
</div>
