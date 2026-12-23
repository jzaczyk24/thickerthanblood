# 0027: One street table behind Whitestone's maps, seams, signs and neighborhood map

## Status

Accepted for Milestone 0.1 (playtest 02, phase 2). Open to review.

## Context

James's second playtest: 12th Road was a dead end off 150th Street, side streets stopped at
invisible edges, every corner sign said "150 ST", and there was no map. Street names, map links
and sizes were repeated in several builders, so they could disagree.

## Decision

- **One table**, `tools/data/whitestone_streets.json`: each map's place in a shared tile frame
  (the 150th Street map's cells, 1 tile = 2 m), the streets as centre lines with their names,
  bus stops, places and where each side story may be pointed at.
  `tools/build_neighborhood.gd` turns it into `data/neighborhoods/whitestone.tres`
  (`Neighborhood`), so the exported game needs no extra file filter.
- **Seams are derived, not authored.** Where a street crosses from one map into its neighbor,
  `tools/whitestone/world.py` makes a seam on both sides. `StreetSeam` (a `Door`) carries the
  spot on the curb, the heading and the companion's place across through
  `GameState.seam_crossing`; it is never saved.
- **Every other edge is closed where you can see it**: hedge on lawn and lots, a street
  barricade on pavement. The neighborhood map draws those ends as "Street closed".
- **Signs and bus stops come from the table**: `LampSign` names the streets that meet at a
  lamp, `BusStop` shows its routes.
- **The neighborhood map** (`NeighborhoodMap`, M or pad Y) is made by `Level` on every map or
  shop the table knows, never in 1990. It locks the player the same way the item menu does.
  It draws only streets in the table, and tests check those are open ground end to end.
  Shops appear once you've been near them (`map_found_<id>`).
- **Marks don't solve anything**: a story that can start shows "!", an objective gets a pin only
  if someone has said where, and a search shows an area. Text is the quest's own objective;
  PLACEHOLDER objectives aren't shown.
- **Building art is drawn per building**: footprints are tidied first, then roof, parapet, wall
  and windows are laid out within one building, so nothing hangs over a neighbor.

## Consequences

- A new street means a table row plus a blockout; seams, signs and map follow.
- `tools/build_whitestone_all.sh` rebuilds everything in order; running it twice changes nothing
  (`tools/stable_ids.py` keeps node ids steady).
- 150th Place no longer crosses 14th Avenue: the traced data has it starting there and running
  south only. The old north leg led nowhere.
- Side streets are laid out straight on the grid; the real 14th Road runs at an angle.
