---
paths:
  - "lib/features/*/presentation/**"
  - "lib/features/*/data/**"
  - "test/features/*/presentation/**"
  - "test/features/*/data/**"
---

# State and data (Riverpod 3, ADR 0002)

- MVVM layers from the official Flutter guide, implemented with Riverpod.
  When an official skill says `ChangeNotifier`, `provider` or `get_it`,
  use a `Notifier`/`AsyncNotifier` and a provider instead.
- ViewModels: `@riverpod` classes extending the generated base, in
  `presentation/`. Expose immutable state. Commands are methods.
- Repositories and services: plain Dart classes in `data/`, provided via
  `@riverpod` functions. Widgets never talk to services directly.
- Domain code (`domain/`) never imports Riverpod.
- Views use `ref.watch` in `build`, `ref.read` in callbacks, and handle
  `AsyncValue` with loading, error and data states.
- Only stable APIs: nothing from `package:riverpod/experimental/`, no
  `StateProvider`, `StateNotifierProvider` or `ChangeNotifierProvider`.
- After changing annotated code run
  `dart run build_runner build --delete-conflicting-outputs`.
- Tests: `ProviderContainer.test()` and provider overrides, no global
  state.
