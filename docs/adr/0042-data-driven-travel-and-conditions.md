# 0042. Travel destinations and access conditions are data

Status: Accepted (James, 2026-12-25). Locked destinations stay off the menu until they are accessible. Builds on ADRs 0031 and 0038.

## Context

The drive menu, its events and the list of neighborhoods it reaches were constants in
`WhitestoneStreet`, so adding an area meant editing the travel code. Access could only name
one story flag.

## Decision

- Each drive destination is a `TravelDestination` file in `data/travel/`: menu line, order,
  neighborhood and arrival (or a scene and spawn), and conditions. `WorldTravel` builds the
  menu from them.
- Conditions are short strings read by `Requirements`: a flag, `not_flag:`, `quest_done:`,
  `quest_stage:`, `party:`, `level:`. The neighborhood table's `requires`, `Door.requires_flag`,
  destinations and side stories all take them. A bare name is still a flag.
- A destination whose conditions are unmet is left off the menu. Doors still refuse out loud.
- Neighborhood state is ordinary story flags named `hood_<id>_<key>`
  (`Neighborhood.state_flag`), so it saves with no save change. `hood_<id>_visits` counts
  arrivals from elsewhere.

## Adding a neighborhood

1. Its street table (`tools/data/queens/<id>.json` with `tools/build_queens_streets.gd`, or
   `tools/data/<id>_streets.json` with `tools/build_neighborhood.gd`) and its scenes, with a
   `SpawnPoint` for each arrival.
2. One `data/travel/<id>.tres`.
3. Run `tools/validate_world.gd` and `tests/unit/test_world_travel.gd`.

## Consequences

Nothing is gated today that was not before: every shipped destination has no conditions.
