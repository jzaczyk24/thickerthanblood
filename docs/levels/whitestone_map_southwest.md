# Whitestone map: the blank southwest (Playtest 05, section 5)

**Finding: no playable streets were lost.** The area west of the 150th Street map and south of
14th Ave (tiles x -96 to 0, y 78 to 164) was never built. It was blank in the drawing because
there was nothing to draw, not because the drawing dropped anything.

Checked:

- Git history: the street table has had the same eight maps and extents in every version, and
  none reaches the southwest. The 150th Street blockout has always been 64 x 164 tiles.
- `tools/data/whitestone_streets.json`, `data/neighborhoods/whitestone.tres`: same maps.
- The eight scenes' ground layers fill exactly the extents the table gives (tested).
- Walkable ground (flood fill of the blockouts): none in the southwest. 150th Street's west
  edge opens only at 12th Rd and 14th Ave.
- `neighborhood_map_page.gd` drew the LDtk ground picture, transparent wherever there is no
  map, over flat block colour.

So there was no connection to restore, and none was added.

## What the map draws there now

`tools/osm/osm_to_context.py` writes `tools/data/whitestone_context.json`, which
`build_neighborhood.gd` puts in the table's `context`. Only the map page reads it: it is not a
street, route, mark, discovery or spawn.

| Drawn | Source | Checked for 2002? |
| --- | --- | --- |
| Cross Island Pkwy and its service roads, 149th St south of 14th Ave | OSM positions; names in Census TIGER 2002 | Existence and name yes; exact line is today's |
| 15th Ave area roads, the parkway ramp and other stubs | OSM | No. Drawn unnamed |
| Greenspace and woods | OSM | No. Today's |

No building footprints (none is checked against 2002) and no new labels. TIGER 2002 lines sit
up to about 100 m off, so they confirm names, not positions. The layer draws under the ground
picture, so nothing inside a built map changes; the closure bars and legend are as before.

## For the art owner

`thicker-than-blood/playtest-05/map/` in project files: `before/` and `after/`, each with
`map_page.png` (640x360), `map_crop.png`, `map_mask.png` (white = nobody can walk there) and
`transform.json` (crop rectangle and tile to page transform); `overlay.png` shows scene
extents, walkable ground, street lines and the context roads. Recapture:

```
xvfb-run -a godot --rendering-driver opengl3 --resolution 640x360 --path . -s res://tools/capture_map_page.gd -- <dir>
```

## Open

- The real 149th St and service road run through what the 14th Ave west map has as houses.
  Whether either ever becomes walkable is James's call.
- The flat squares between 149th and 150th, between 150th and Clintonville, and along the
  south edge are also unbuilt. Not part of this item; left as they were.
