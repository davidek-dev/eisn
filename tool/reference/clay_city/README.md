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

Known limits: about half of the test buildings (306 of 572) have no height in
OpenStreetMap and get a guessed one, the bay was drawn by hand, extra trees
are scattered on parks. One large picture takes minutes on two CPU cores, so
the app needs a simpler GPU version. Every shared picture must show
"© OpenStreetMap".
