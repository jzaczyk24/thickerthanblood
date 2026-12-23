# Level: 150th Street, Whitestone

Scene: `src/levels/whitestone_150th_st/whitestone_150th_st.tscn` (main scene).
Extent: 150th Street from **12th Road** south to the **Cross Island Parkway**, two
blocks, plus the parkway interchange at the southern edge.

![Whole level](../images/150th_street_map.png)

## Source and scale

- Everything is traced from **OpenStreetMap** (© OpenStreetMap contributors, ODbL),
  fetched 2026-12-16: real building footprints, roads by class, sidewalks, crossings,
  parking lots and aisles, trees and scrub, walls and fences, and street furniture.
- **1 tile = 2 m**, uniform. The level is 64 × 164 tiles (2048 × 5248 px).
- **North is up.** The real street grid runs about 16° east of north. The map is rotated
  so 150th Street is vertical, which keeps footprints on the tile grid.
- Pipeline, all re-runnable:
  1. `tools/osm/150th_street_osm.json`: trimmed OSM extract (bbox
     -73.8168,40.7862,-73.8108,40.7908).
  2. `python3 tools/osm/osm_to_blockout.py tools/osm/150th_street_osm.json tools/data/150th_street_blockout.json`
     rasterises it (ground tile per cell, solid cells, props, labels). Standard library only.
  3. `godot --headless --path . -s res://tools/build_150th_street.gd` writes the scene.
     `tools/build_whitestone_all.sh` runs all of this with the neighboring streets.
  Once the level is edited by hand, stop re-running step 3.

## What's modelled

| Real feature | In the level |
|---|---|
| 12th Road, 14th Avenue | Full-width cross streets with centre lines and crosswalks |
| 150th Street | Two-way road with centre line, kerbs and sidewalks; it bends slightly west at the south end |
| Building footprints (79) | Solid blocks traced from OSM outlines; the bottom row is a wall with windows (FFVI-style front facing south) |
| Parking lots and aisles | Walkable parking tiles (west lot near 14th Avenue, east rear aisle) |
| Cross Island Parkway | Runs diagonally NW → SE across the bottom; the mainline is solid, with the service roads and the ramp from 150th Street walkable |
| Wooded and scrub embankments | Solid tree tiles along the parkway |
| Walls, fences, retaining walls | Solid railing tiles |
| Bus stops (4), bike racks (2) | Placeholder props at the curb; stops and their routes come from `tools/data/whitestone_streets.json` |
| 14th Road | Meets 150th Street at the service road and carries on east (ADR 0027) |

Building colours (placeholder palettes): brown and tan for residential or unknown use,
olive for retail, blue-grey for civic (church, post office), red for food and drink,
grey for small outbuildings such as garages.

## Doors

- **Pizzeria = Freddy's, 12-66 150th Street** (James, 2026-12-16). OSM has no 12-66, so
  it is the corner building OSM tags 12-68 (way 284640453), repainted orange, door in cell
  (26, 55) of its east wall facing 150th Street. Walk into the wall at the door to enter
  `src/levels/pizzeria/pizzeria.tscn` (walking up the sidewalk past it doesn't); walking
  out puts you at spawn point `pizzeria_front`, just south of the door. A new game starts
  a few steps north of the door. Set in `tools/build_150th_street.gd`
  (`PIZZERIA_OSM_ID`, `PIZZERIA_DOOR_CELL`, `NEW_GAME_SPAWN`). The blockout now records
  each building's cell bounds.

## Art: the whole street

James approved Freddy's corner (2026-12-17, "looks good. build the rest"). The rest of
the street is generated from the blockout with the same art pack:

- `tools/build_street_art.gd` writes `src/levels/whitestone_150th_st/street_art.tscn`
  (derived; re-run it, don't hand-edit). The street builder instances it into `World`
  and hides every placeholder tile in `World/Buildings` (collision kept).
- Ground: slabs, kerbs (rounded at corners), roads, centre lines, crosswalks, parking,
  grass, and a few leaves. Solids: brick walls with sash windows on homes, glass and a
  striped awning on street-facing shops (the red awning carries Freddy's name, so it is
  not reused), coping and roofs; hedge for the parkway woods, coping for railings.
- Props: a 150 St lamp at each corner where a crosswalk meets 150th Street, hydrants on
  two-tile-wide kerb runs only, and maples on grass well away from any path. Bus stops
  and bike racks are still placeholders (no art yet).
- Hand-authored scenes such as `freddys_corner.tscn` draw above the generated art.

## Art pass: Freddy's corner (first trial)

Brief: [whitestone_art_brief.md](whitestone_art_brief.md).

- **Source:** `src/levels/whitestone_150th_st/freddys_corner.tscn`, authored separately
  and instanced into `World` by `tools/build_150th_street.gd` (`FREDDYS_CORNER`), so
  re-running the street builder never overwrites it. `tools/build_freddys_corner.gd`
  seeded it; once it is edited in the editor, stop re-running that.
- **Freddy's:** `shops/freddys_east.png` as a `StreetProp`, top left (672, 1536), base on
  the footprint's top line (y 1664) so actors on the sidewalk always draw in front.
- **Placeholder art hidden, collision kept:** `World/Buildings` is a `CoveredTileLayer`;
  Freddy's cells (x 21-26, y 52-58) stop drawing but keep their tiles and collision. The
  two southeast footprint cells (25, 58) and (26, 58) were never solid; the art leaves them
  as paved sidewalk.
- **Paving:** `street.tres` on `Paving` (z -9) and `SurfaceMarks` (z -8, mat, leaves) over
  the sidewalk x 27 and kerb strip x 28 from row 44 to 14th Avenue. The kerb strip is
  visual widening only; physics is unchanged.
- **Props:** `StreetProp` (origin at the ground point, optional small solid footprint):
  the 150 St lamp at the corner and a hydrant north of the spawn, both on the kerb edge
  outside the one-tile lane. The sedan, maple and other props are left out of this pass.

- **Bodega = the 7-Eleven's spot** (James, 2026-12-17): OSM way 284640853, 149-48 14th
  Avenue. Like the real store its door faces the parking lot off 14th Avenue, so it is on
  the north wall at cell (12, 80): walk down into it from the lot. A striped awning and a
  mat mark the entrance. Inside: `src/levels/bodega/bodega.tscn` (`tools/build_bodega.gd`),
  a clerk with PLACEHOLDER lines (`data/dialogue/bodega_counter.txt`) selling
  `data/shops/bodega.tres`. The in-game name is a placeholder; no real brand appears.
- **Clothing and gear shop = the Jumbo 99 Cent spot** at 12th Road (James, 2026-12-17):
  OSM way 284640355, 12-42 150th Street. Door on the east wall at cell (26, 16), facing
  150th Street like Freddy's (walk into the wall from the sidewalk); a turned awning and a
  mat mark it. Inside: `src/levels/clothing_shop/clothing_shop.tscn`
  (`tools/build_clothing_shop.gd`), a clerk with PLACEHOLDER lines selling
  `data/shops/clothing_shop.tres` (placeholder gear in `data/equipment/`).

## Reference labels (debug only)

What OSM lists on the stretch **today** is shown as small labels in the level. They are
in the `debug_only` group and hide with the debug overlay (F3 or the gamepad Back button).
They are reference only, not game content: no real business name goes into the game.

| Today (OSM, 2026) | Kind | Where |
|---|---|---|
| Jumbo 99 Cent Discount | general store | Block 1, west, at 12th Road |
| Blessed Presbyterian Church | place of worship | Block 1, east, at 12th Road |
| Casa Asia | restaurant | Block 1, west, at 14th Avenue. James: a Chinese and sushi place that does everything, none of it well |
| End Zone Sports Bar | bar | Block 2, west, at 14th Avenue |
| 7-Eleven | convenience store | Block 2, west |
| Two dentists | dentist | Block 2, east |
| Starbucks | cafe | Block 2, west, set back |
| Whitestone Post Office | post office | Block 2, west, south end |

## Open questions

- **2002 accuracy.** OSM shows the street today. Which storefronts existed in 2002, and
  which become the game's bodega, pizzeria and clothing and gear shop, is James's call.
- **Doors** are not placed yet (task 6). Following the north-up FFVI convention, they go
  on each building's south wall.
- Traffic signals, hydrants and lamp posts exist in OSM only partly and are left out.
- Building heights are not used beyond telling outbuildings from houses.
