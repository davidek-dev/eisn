# ADR 0007: Map tiles from OpenFreeMap

- Status: accepted on the branch `redesign`, for the owner to confirm with it
- Date: 2026-12-29
- Issue: EIS-103

## Context

The shared picture of a run shows the real city. Until now the app had no
internet permission. Buildings, water and streets of the whole world do not
fit on a phone, so some of the map has to be loaded.

## Decision

- **Vector tiles from OpenFreeMap** (`tiles.openfreemap.org`), free and
  without a key, data from OpenStreetMap. Read with a small reader of our
  own, no map package.
- **Nothing is loaded before the user allows it** on the share screen
  (setting `map.online`). After that only when a picture is opened.
- **The server learns which squares of about 1.5 km are asked for** and the
  IP address, like any website. No route, account or identifier is sent.
- Tiles are kept in the cache folder for 30 days.
- **Start and finish are cut off** before anything is drawn: 200 m around
  points that are shifted from the real ones, the same shift for every run
  from the same place.
- Every picture shows the source of the map.

## Consequences

- The release app now holds the INTERNET permission. `docs` and the texts in
  the app must not claim that it is offline.
- The public server gives no guarantee. When it is gone, only the picture is
  missing; `MapTiles` is the one place to change.
- The hidden circles do not protect someone whose whole run is close to
  home: very short runs hide only a tenth of their length.
