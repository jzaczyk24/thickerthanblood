# 0036: LDtk for level authoring (evaluation)

## Status

Accepted (2026-12-24): James chose the recommendation, the hybrid for new neighborhoods.
Proposed 2026-12-23. No playable map is migrated; Whitestone keeps its builders, and each map
that moves still needs James's approval.

James, 2026-12-23, after the evaluation: "let's test getting our art the LDtk maps. At the
very least, we should be using LDtk for the in game map interfaces." Both were built; see
"Follow-up" below.

## Context

Whitestone's maps are not hand-built in the Godot editor. Python scripts write one blockout
JSON per map (ground, solids, buildings, spots), GDScript builders turn those into scenes,
doors, NPCs and art, and the street table (ADR 0027) joins them. The scenes are
regenerated, so hand edits to them are lost. Moving a house means editing numbers in code.

LDtk 1.5.3 is free and MIT-licensed. On James's Mac it has no command line interface.

## What was built

A proof of concept in `source/levels/` holding all 8 Whitestone street maps, and
`tools/ldtk/` to convert both ways (see `docs/production/ldtk.md`).

## Measured

- Blockouts to LDtk and back: all 8 files byte-identical, also after a save in LDtk 1.5.3.
- Building from LDtk with the unchanged builders: no scene differs from the committed one.
  Quests, triggers and saves are therefore untouched.
- Moving the deli door two tiles: one scene changes, three positions (door, spawn, door
  art). The test `test_places_and_stories_stand_where_the_table_says` fails, because the
  street table still records the old cell. Those two must be edited together.
- A second LDtk save changes nothing. Level files totalled 1.4 MB before the art layers,
  about 5 MB with them.
- `git merge-file` on edits to LDtk's saved format (made by script, not by mouse): two
  different spots, or ground far apart, merge; the same spot, two cells on one line, or two
  new entities conflict.

## Evaluation

| Need | How it fares in LDtk |
|---|---|
| Streets and sidewalks | Good: paint them. Seams stay derived from the street table |
| Tiles, collision | Good: one collision tile layer |
| Building footprints | Good: rectangle plus a footprint layer |
| Props, NPCs, shop entrances | Good where the builder reads a named spot. `build_whitestone.gd` reads about 24 by name but also hard-codes many tile positions, and `build_150th_street.gd` keeps its doors and start point in constants |
| Triggers, encounter zones | Positions only. Behaviour stays in the builders |
| Neighborhood transitions | Shown for reference; authored in the street table |
| Navigation, pathfinding | None, and the game uses none. The walk tests still apply |
| Godot import | Through our converter; no add-on |
| Diffs | One line per tile or field; ground is 35 cells a line |

The community add-on `heygleeson/godot-ldtk-importer` (MIT) was read, not run. It makes its
own scenes from LDtk (tile maps and placeholder entities), so doors, NPCs and quests would
have to be rebuilt by post-import scripts, and its README names LDtk 1.4.1.

## Options

| | 1. Keep as is | 2. LDtk as primary | 3. Hybrid |
|---|---|---|---|
| Layout is edited | In Python and JSON | In LDtk | In LDtk |
| Gameplay logic | GDScript builders | Rebuilt around an importer | GDScript builders, unchanged |
| Migration cost | None | High: replace builders, street art, many tests | Low per map: LDtk becomes that map's source and its Python generator is retired |
| Upkeep | Coordinates by hand | Add-on version tracking, post-import scripts | About 500 lines of converter |
| Benefit | Nothing new to learn | One visual editor for everything | Visual layout, same game behaviour |
| Limits | Slow to shape a neighborhood | Risk to quests and saves | No final art in the editor; some positions still in code |

## Recommendation

**Hybrid, for new neighborhoods.** LDtk owns layout (ground, footprints, collision, spots);
Godot builders keep behaviour; the street table keeps how maps join. Leave Whitestone on its
current sources: it works, and 150th Street is generated from OpenStreetMap, so moving it
gives up re-generation.

Do not adopt option 2.

## If James approves the hybrid

1. Try it: James edits one map on the Mac and judges whether painting beats describing.
2. For each map that moves: retire its generator, have `ldtk import` write its blockout,
   and check the committed blockout matches the LDtk source in `validate.sh`.
3. Move hard-coded door and NPC positions into spots as each map is touched.
4. Add a check that street-table door cells match the spots.

For new neighborhoods this fits beside the grayboxes of the exploration framework (open
PR 57): the graybox sets streets and walk times, and LDtk would author the real maps.

## Follow-up: art in the editor, and the map screen

- **Art in LDtk.** `tools/ttb.sh ldtk art` instances each built street scene and copies what
  it draws into Art layers: paving, structures and roof edges as tiles; fronts, lamps,
  trees and cars as entities. It is a picture of the builders' output, not a source: editing
  it changes nothing in the game. LDtk can't rotate, so rotated sprites are saved as turned
  copies in `source/levels/art_turned/`. Signs and placeholder blocks that a script paints,
  and characters, are not shown.
- **Map screen.** The neighborhood map's ground is now a picture drawn from the LDtk layout
  (`tools/ttb.sh ldtk map`, `data/neighborhoods/whitestone_map.png`): footprints, roads,
  sidewalks and paths, in place of flat street lines. Names, shops, bus stops and story
  marks still come from the street table. A neighborhood without a picture draws as before.
- This reads "in game map interfaces" as the map screen.
- **Consequence.** LDtk is now a source for one thing in the game, the map screen's ground.
  Changing a playable street means updating the LDtk project too; `validate` warns when the
  two differ.

## Consequences of rejecting it

Delete `source/levels/`, `tools/ldtk/`, `docs/production/ldtk.md` and the map picture, and
revert the change to `NeighborhoodMapPage`.
