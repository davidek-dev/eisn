# ADR 0002: MVVM layers with Riverpod 3

- Status: accepted
- Date: 2026-12-17
- Issue: EIS-3

## Context

eisn. combines many asynchronous sources into one view: the date, the
plan, the training log, and later Health Connect, Hevy and Google
Calendar. Most screens show derived state ("what do I do today" depends on
all of them). The plan logic and the AI guardrails need thorough tests.

Two options were compared:

1. The official Flutter architecture guide: MVVM with `ChangeNotifier`
   view models, repositories and constructor injection.
2. The same MVVM layers, with Riverpod 3 for state and dependency
   injection.

## Decision

Use the layers of the official Flutter guide and implement them with
Riverpod 3 (`flutter_riverpod`, `riverpod_annotation`,
`riverpod_generator`).

| Layer | Implementation |
| --- | --- |
| View | `ConsumerWidget` / `ConsumerStatefulWidget` in `presentation/` |
| ViewModel | `Notifier` / `AsyncNotifier` (code generated with `@riverpod`) in `presentation/` |
| Repository | plain Dart class, exposed through a provider, in `data/` |
| Service | wraps one external source (database, Health Connect, HTTP), in `data/` |
| Domain | pure Dart functions and models, no Riverpod, in `domain/` |

Rules:

- Only stable APIs. Nothing imported from `package:riverpod/experimental/`
  (offline persistence, mutations) until it is stable.
- No legacy providers (`StateProvider`, `StateNotifierProvider`,
  `ChangeNotifierProvider`).
- Domain code stays free of Riverpod so it can run in the MCP server.

## Consequences

- Derived state and caching come from the framework instead of manual
  wiring.
- Tests can override single providers and use `ProviderContainer.test()`.
- Code generation adds `build_runner` to the workflow.
- The official Flutter agent skills describe `ChangeNotifier`. Agents get
  `.claude/rules/state.md` to translate that guidance to Riverpod.
