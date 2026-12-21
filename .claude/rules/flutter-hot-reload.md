---
paths:
  - "lib/**/*.dart"
---

# Proactive hot reload

Adapted from the official Flutter agent rules
(github.com/flutter/agent-plugins, `rules/flutter-hot-reload.md`,
BSD-3-Clause, Copyright The Flutter Authors).

When you edit a `.dart` file under `lib/` and an app is running:

1. Skip files outside `lib/` and changes that only touch comments or
   whitespace.
2. Find the running app with the Dart MCP server (`dtd`,
   `list_running_apps` or `vm_service`).
3. Call `hot_reload` after changes to widgets, `build` methods or simple
   methods. Call `hot_restart` after changes to `initState`, global or
   static state, or `main()`.

If no app is running, do not start one just to reload.
