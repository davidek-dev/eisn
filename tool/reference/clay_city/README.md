# Clay city

Prototype behind the shared picture of a run (design canvas, round 9): a
small clay model of the real city with the route as a glowing line. Not part
of the app.

1. `prep.py` reads an OpenStreetMap extract (`.osm.pbf`). The test used the
   Helsinki sample that ships with the Python package `pyrosm`.
2. `model.py` turns buildings, water, parks and the route into a height map
   and cuts off the first and last 5 % of the route for privacy.
3. `rt.c` renders it with soft light (sun, sky and the glow of the route).
   Arguments: name, map size, picture size, samples, turn, tilt, scale,
   shift.
4. `look.py` colours one render as night, clay or coral.

## Fast version

`fast.c` makes nearly the same picture in about 2 seconds instead of 3.5
minutes on the same two CPU cores (2160x3000, measured 2026-12-29). It bakes
sun, sky light and the glow of the route into the map once, then paints every
picture column from front to back. This is the version to port to the app;
the time on the Pixel is not measured yet.

- `model2.py`: the city as a disc (`MODE=disc`) or as the full area.
- `cards.py`: the city inside the training ring, numbers as real balls, the
  opening animation and 24 angles for turning.
- `close.py`: the close-up card. `cal.py`: the month as clay towers.

Known limits: about half of the test buildings (306 of 572) have no height in
OpenStreetMap and get a guessed one, the bay was drawn by hand, extra trees
are scattered on parks. With `rt.c` one large picture takes
minutes on two CPU cores. Every shared picture must show
"© OpenStreetMap".
