# ADR 0001: On-device first, no backend

- Status: accepted
- Date: 2026-12-17

## Context

eisn. starts as a personal app. Running costs have to stay at zero, and
the data involved (heart rate, weight, sleep, body photos) is sensitive.
Paid model APIs would create a recurring cost per request.

## Decision

- No backend. All data is stored locally in the app.
- External data comes from Health Connect, which other apps already fill.
- AI features run on the device with open models. When a stronger model is
  useful, Claude reads the data through a local MCP server under the
  user's own subscription.
- A deterministic rule engine owns all training decisions.

## Consequences

- No sync between devices until an export or a self-hosted option exists.
- Model quality is limited by what runs on a phone. Evals decide which
  features ship.
- The app works offline and has no server to secure or pay for.
