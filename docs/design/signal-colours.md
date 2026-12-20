# Signal colours (pain traffic light)

The one exception to the three colour roles in `.claude/rules/ui.md`.
The pain traffic light (EIS-13) needs green, amber and red, which the
coral palette does not have. They are kept in one place, `EisnSignal` in
`lib/core/design/tokens.dart`, and used by `EisnPainIndicator` and `EisnPainDot`. The dot is allowed only
next to a label that names the level in words.

| Level | Dark mode | Light mode |
| ----- | --------- | ---------- |
| green (no pain)   | `#5BC389` | `#2E7D4F` |
| amber (some pain) | `#F0B24A` | `#9A5B00` |
| red (stop)        | `#FF6B6B` | `#C62828` |

Rules:

- The colour is a dot only. The level is always also written as text
  ("no pain", "some pain", "stop") and spoken by screen readers, so it
  never depends on colour alone.
- Every colour keeps at least 3:1 against the background and the surface
  of its mode (`test/core/design/components/signal_colors_test.dart`).
- No other widget may use them. `test/core/design/signal_colors_usage_test.dart`
  fails when `EisnSignal` appears outside `tokens.dart` and
  `eisn_pain_indicator.dart`.
- Do not use them for anything else, for example charts or buttons. Use
  the accent or neutral colours there.
