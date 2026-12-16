# Level: 150th Street, Whitestone

Scene: `src/levels/whitestone_150th_st/whitestone_150th_st.tscn` (main scene).
Extent: 150th Street from **12th Road** south to the **Cross Island Parkway**
(north service road), two blocks, with the parkway trench and the 150th Street bridge
at the southern edge.

![Whole level](../images/150th_street_map.png)

## Source and scale

- Street geometry, cross streets and building footprints come from
  **OpenStreetMap** (© OpenStreetMap contributors, ODbL), queried 2026-12-16.
  Positions are building centroids projected onto the 150th Street axis.
- **1 tile = 2 m**, uniform. The real stretch is 263 m (12th Road to the service road),
  so 132 tiles; the level is 48 × 152 tiles (768 × 2432 px). Walking end to end takes
  about 30 seconds.
- **North is up.** The real street runs about 16° east of north; it is straightened.
- Measurements are in `tools/data/150th_street_blockout.json`, and
  `tools/build_150th_street.gd` turns them into the scene. That generator is for the
  first blockout only. Once the level is edited by hand, don't re-run it.

## What's modelled

| Real feature | In the level | Tile rows (y) |
|---|---|---|
| 12th Road (residential, 2-way) | Full-width cross street, centre line, crosswalks | 7–11 |
| Block 1: 12th Road → 14th Avenue (109 m) | West: continuous row of 2-storey attached buildings (12-42 to 12-68). East: corner building with a church, then smaller and set-back buildings (12-53 to 12-61) | 14–58 |
| 14th Avenue (2-lane) | Full-width cross street, crosswalks | 61–66 |
| Block 2: 14th Avenue → parkway (154 m) | Commercial strip on both sides: OSM tags most of these as retail (14-17 to 14-41 east, 14-20 to 14-28 west). Post office on the west side near the south end | 69–135 |
| Cross Island Parkway north service road (one-way) | Full-width road, no centre line | 138–143 |
| Cross Island Parkway (below grade) | Railing, then solid parkway lanes; 150th Street continues on a bridge | 144–151 |

Building colours (placeholder palettes):

| Palette | Meaning |
|---|---|
| Brown / tan, alternating | Residential or unknown use (alternated so neighbours read as separate buildings) |
| Olive | Tagged retail in OSM |
| Blue-grey | Civic: the church (block 1, east corner) and the post office (block 2, west) |

Buildings away from the street (yards, buildings facing the cross streets) are 5×5
tile blocks at their real offsets, skipped where they would overlap.

## Simplifications and open questions

- **2002 accuracy.** OSM shows the street as it is today. Uses and even some buildings
  may differ from 2002. Business names are deliberately left out: what each storefront
  was in 2002, and which ones become the game's bodega and pizzeria, is James's call.
- **Facades face east and west.** With north up, street-facing walls aren't visible in
  a 3/4 top-down view; only roofs and the south wall row show. Options: keep it (most
  faithful), or rotate the map so 150th Street runs left to right and the facades on
  one side face the camera. Decide before final art.
- **Lot detail** (driveways, the parking lot behind the west side of block 2, yards,
  fences, trees, the on-ramp near the south end of block 2) isn't modelled yet.
- **Street furniture** (lamp posts, hydrants, parked cars, bus stops) isn't placed yet.
- **14th Road** appears in OSM only as addresses near the south-east corner and isn't
  drawn as a street.
- Building widths are estimated from the spacing between neighbouring buildings, not
  traced from footprints.
