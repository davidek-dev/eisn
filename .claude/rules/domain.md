---
paths:
  - "lib/features/*/domain/**"
  - "test/features/*/domain/**"
---

# Domain code

- Pure Dart. No imports from `package:flutter`. The same code runs in the
  app, in tests and later in the MCP server.
- Pure functions and immutable models. Inject `DateTime now` instead of
  calling `DateTime.now()` inside domain logic.
- Every public function has a unit test. Write the test first.
- The plan engine must match `tool/reference/plan_generator/` day by day.
  When the Python reference and the Dart code disagree, the reference wins
  unless an ADR says otherwise.
- Numbers from training science (paces, limits, deload rhythm) come from
  `docs/sources/`. Cite the source in a doc comment.
- Safety limits are not configurable by the AI layer: max +10 % weekly
  volume, pain traffic light, deload every 4th week (the progression after run 12 has none, ADR 0003).
