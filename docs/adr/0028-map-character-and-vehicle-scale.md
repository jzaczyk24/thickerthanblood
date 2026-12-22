# 0028: map characters at 1.25x, vehicles at 1.6x

Status: Accepted (2026-12-22, James, from the playtest 02 comparison renders)

## Context
Playtest 02 found people too small indoors and out and cars still too small
(PR #54 had enlarged only the passing car by 25%). James compared candidates
and chose characters at 1.25x and vehicles at 1.6x of the then in-game size.

## Decision
- `MapScale.CHARACTER = 1.25` and `MapScale.VEHICLE = 1.6`
  (`src/world/map_scale.gd`). Art files are unchanged; sprites are scaled with
  nearest filtering about their node origin, so feet and wheels stay put.
- People: applied by `DirectionalSprite` (player, follower, NPCs, encounter
  enemies, cutscene poses); combat and the art review opt out with
  `map_scaled = false`. Also the travel cutscene brothers, pets, carried
  items, the hand truck, the mirror, prompt anchors, "!" marks, speech bubbles
  and Alex's follow distance. Portraits, battle sprites and UI are unchanged.
- Vehicle baseline 1.0 is the art at its own size (1990 sedan 166x60, 2002
  sedan 72x126). This replaces the passing car's 1.25, it does not stack.
- Feet collision (radius 10) is unchanged. Car footprints grow with the art.
  Kerbside cars grow into the road, not onto the sidewalk. The 1990 parked
  sedan keeps its footprint depth so the sidewalk and cart route keep theirs.
- Tiles, buildings, furniture and camera are unchanged.

## Consequences
- 1.25 and 1.6 are not whole multiples, so art pixels are drawn at uneven
  widths (worst at 1x and 2x windows). Redraw at native size to remove this:
  characters 60x80 cells, sedans 266x96 (side) and 115x202 (top).
- A top-down sedan (115 px wide) is wider than one painted lane on the streets.
- Amends ADR 0004's "world art is not scaled" for these sprites.
