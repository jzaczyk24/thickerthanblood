# 0032. Graybox neighborhoods

Status: Accepted (boundaries approved by James, 2026-12-23)

## Context

ADR 0031 left the other neighborhoods alone because their boundaries had not
been approved. James approved the "Established map" table in
`docs/STORY_BIBLE.md` as written. The sprint brief asks for noncanonical
graybox shells that reuse the exploration framework and are clearly
development content.

## Decision

- `tools/data/graybox/<id>.json` lists each area's streets in order, each with a
  real point on it (OpenStreetMap, fetched 2026-12-23), the angle its avenues
  run from true east, and the bible's walk time.
- `tools/build_graybox.gd` turns the points onto the neighborhood's own grid,
  scales so the longer way across takes the bible's walk time at 160 px/s, and
  writes `src/levels/graybox/<id>.tscn` and `data/neighborhoods/<id>.tres`.
- A graybox table has `graybox = true` and streets only: no places, people,
  shops, stories or buses. The neighborhood map and world checker work on it
  unchanged.
- The only way in is the developer picker (the map button on the title screen, debug
  builds). Cancel returns to it. There is no item menu, so nothing walked there
  can be saved over a real game.

## Simplifications

- Streets are straight and square to each other. Diagonals (Kissena Blvd,
  Merrick Blvd, Jackson Ave) are squared up or left out, and minor streets are
  omitted.
- Jamaica's stretch from the Van Wyck to Sutphin is compressed to 35%, as the
  bible asks. Jamaica's Merrick Blvd is placed by hand just east of 168th St.
- Center Blvd is left out of Long Island City; it postdates 2002.
- Malba is one estate with no streets; the house's size is a placeholder.
- Jackson Heights has no target time and uses Whitestone's 2 m a tile.
- The scale differs per area (0.9 to 2.3 m a tile) because the walk times were
  matched rather than one scale kept. When an area is built for real, choose
  its scale after playing the graybox.

## Consequences

The graybox scenes and tables ship inside release builds but nothing reaches
them. When an area is built for real, its own street table replaces the
graybox one (same id), and its `MapAreas` entries move over.
