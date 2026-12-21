# Architecture

This document describes how eisn. is structured and why. Decisions with
lasting impact are recorded as ADRs in [`docs/adr/`](adr/).

## Goals

1. **Useful every day.** The today view answers one question: what do I
   do now, with exact values.
2. **Zero running cost.** No backend, no paid APIs. Data stays on the
   phone, AI runs on the phone.
3. **Rules before models.** Training decisions come from a deterministic
   rule engine. AI proposes, rules validate, the user confirms.
4. **Private by default.** Health data and photos never leave the device
   unless the user exports them.

## Layers

```mermaid
flowchart TB
    subgraph UI["presentation"]
        screens["screens and widgets"]
        ds["design system<br/>lib/core/design"]
    end

    subgraph APP["application"]
        state["view models (Riverpod)"]
        usecases["use cases"]
    end

    subgraph DOMAIN["domain - pure Dart, no Flutter imports"]
        plan["plan engine"]
        rules["rule engine"]
        paces["pace model (VDOT)"]
    end

    subgraph DATA["data"]
        db[("local database<br/>Drift / SQLite")]
        hc["Health Connect"]
        hevy["Hevy API"]
        cal["Google Calendar"]
    end

    subgraph AI["AI layer - on device"]
        llm["local LLM"]
        rag["embeddings + vector store"]
        tools["tool calls"]
    end

    screens --> state --> usecases
    usecases --> plan & rules & paces
    usecases --> db & hc & hevy & cal
    tools --> rules
    llm --> tools
    rag --> llm
    db --> rag
```

The domain layer has no dependency on Flutter. The same code runs in the
app, in unit tests and later in the MCP server.

## Folder structure

Code is grouped by feature, each feature with the same internal layers.

```
lib/
  app.dart                 MaterialApp, theme, localization
  main.dart
  core/
    design/                tokens, theme, wordmark, components
    database/              Drift database, tables, provider
    time/                  clock provider (inject "now"); the plan engine
                           takes calendar dates, convert at the edge
                           with PlanDate.fromLocal
  features/
    plan/
      domain/              plan engine, models (pure Dart)
      data/                repositories, persistence
      presentation/        today view, week view
    run/
    strength/
    sleep/
    body/
    shell/                 navigation shell
  l10n/                    ARB files, generated localizations
test/                      mirrors lib/
drift_schemas/             committed schema snapshots for migration tests
tool/                      scripts that are not part of the app
docs/                      architecture, ADRs, assets
```

## Planned packages

| Concern | Choice | Status |
| --- | --- | --- |
| State | MVVM layers with Riverpod 3 (code generation) | decided, ADR 0002 |
| Persistence | Drift (SQLite), `drift_flutter` | adopted, EIS-3 |
| Navigation | go_router | adopted, EIS-7: `StatefulShellRoute.indexedStack`, one branch per section |
| Health data | `health` (Health Connect), read only | adopted, EIS-17 |
| Localization | `flutter_localizations` + `gen-l10n` | in place |
| On-device LLM | flutter_gemma / LiteRT or ML Kit GenAI | spike, EIS-23 |
| Pose detection | ML Kit Pose Detection | v0.4, EIS-27 |

## Data sources and terms

| Source | Access | Used for |
| --- | --- | --- |
| Strava | via Health Connect only | runs (time, distance, heart rate) |
| Withings | via Health Connect | weight, body fat |
| Pixel Watch | via Health Connect | heart rate, sleep |
| Hevy | Hevy API (Pro) | strength workouts |
| Google Calendar | Calendar API | blocking planned sessions |

Strava's API agreement forbids passing API data to AI models. eisn. does
not use the Strava API. Runs arrive through Health Connect, where the user
has shared them.

### Health Connect permissions

eisn. only reads, and asks for six permissions, each declared in
`AndroidManifest.xml` and requested from `healthReadTypes` in
`lib/features/health/data/health_connect_source.dart`:

| Permission | Used for |
| --- | --- |
| `READ_EXERCISE` | runs and strength sessions |
| `READ_DISTANCE` | distance of a workout |
| `READ_HEART_RATE` | average heart rate of a workout |
| `READ_WEIGHT`, `READ_BODY_FAT` | body weight and body fat |
| `READ_SLEEP` | sleep sessions |

No write permissions, no location, no activity recognition, no
background or history permission: Health Connect shares 30 days. Nothing
read is stored yet. The privacy rationale that Health Connect links to is
the text above the connect button in the settings. Before a Play Store
release a public privacy policy is needed as well.

## AI guardrails

```mermaid
sequenceDiagram
    actor U as user
    participant L as local LLM
    participant R as rule engine
    participant P as plan

    U->>L: "my knee hurts, what now?"
    L->>R: propose(change)
    R-->>R: check pain light, +10 % rule, deload
    alt change passes the rules
        R->>U: show proposal with reason
        U->>P: confirm
    else change violates a rule
        R->>L: reject with reason
        L->>U: explain and offer the safe option
    end
```

The model never writes to the plan directly. Every change goes through the
rule engine and needs a confirmation by the user.

## Privacy

- All data lives in the app's private storage.
- The database (health data, GPS routes) is excluded from Android Auto Backup
  and device transfer; export/import is the backup path (ADR 0005).
- Progress photos are encrypted at rest and excluded from Android backup,
  exports and the MCP server.
- No analytics, no crash reporting with personal data.
- Secrets (API keys) live in secure storage and never in the repository.
