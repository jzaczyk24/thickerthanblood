# 0031: One exploration framework for every neighborhood

## Status

Accepted for the World's Borough sprint (2026-12-22). Open to review. Builds on ADRs 0002,
0019, 0025, 0026 and 0027.

## Context

Whitestone works, but only its own playtests proved it: nothing checked a map for dead exits or
unreachable people, side stories had no prerequisites, staged NPC moves were forgotten on
reload, and nothing said how a second neighborhood would be added.

## Decision

- **A neighborhood is one `Neighborhood` resource** built from a street table. Besides maps,
  streets, seams, places, bus stops and story spots it now holds `arrivals` (named arrival
  points), `music_cue` (used by a street scene that names none) and an optional `requires` story
  flag on a place. Walking in it sets `hood_found_<id>`. A second neighborhood adds a table and
  scenes; no core class changes.
- **`WorldValidator` checks any table** with the player's own collision circle: exits and their
  spawns, arriving inside an exit or wall, everything walkable to from every spawn, story spots
  and nodes, arrival points, seams both ways, character scale.
  `tools/validate_world.gd` prints problems; the test suite runs it.
- **Story access** is visible, never an invisible wall: a `Door.requires_flag` that refuses and
  says so (set from the table), or a drawn barrier with a `FlagGate` on a street.
- **Shop doors offer a prompt** ("Enter Freddy's"), from the table's names. Walking in still works.
- **Side stories** stay `QuestData` over one stage flag (ADR 0019), plus `requires_flags`,
  `requires_quests`, `Quests.data_problems()`, and generic dialogue steps `check_item_`,
  `give_item_` (once ever), `take_item_` and `check_quest_`. Pinche Gato's scripts, events and
  rewards are unchanged.
- **NPCs**: a `WalkOnEvent` remembers its walk (`moved_<event>`); `Patrol` is opt-in ambient
  movement that waits for the player and keeps collision. Nothing canonical patrols.
- **Development tools**, debug builds only: `WorldInspector` (F7). The F3 / pad Back overlay and
  its map labels are now ignored in release builds.

## Save compatibility

Save version stays 1. Everything new is a story flag, so old saves load: missing
`hood_found_` and `moved_` flags just start unset (a pre-sprint save made mid Pinche Gato shows
the old man back at his first spot, as before). No migration.

## Adding a neighborhood

1. `tools/data/<id>_streets.json` with the same keys as `whitestone_streets.json`.
2. Scenes for its maps and rooms, each with `SpawnPoint`s and `Door`s / `StreetSeam`s.
3. Build the table (`tools/build_neighborhood.gd`), then run `tools/validate_world.gd`.

## Consequences

- `tools/build_neighborhood.gd` and `tools/whitestone/` still read Whitestone's file names; the
  second neighborhood should parameterize them rather than copy them.
- Geography for Flushing, Astoria, Long Island City, Jamaica, Jackson Heights and Malba is not
  approved, so no street tables or graybox maps were made for them.
