# QGIS: geographic reference

The reference for where things are in Queens, circa 2002. It informs level design. It does not
generate maps, and the game does not read it (ADR 0035).

| Path | What it is |
|---|---|
| `source/geo/queens_2002.qgs` | The master project. Open this in QGIS |
| `source/geo/layers/*.geojson` | **The source.** One file per layer, WGS84, one feature per line |
| `source/geo/sources.json` | Every source, with date, licence and whether it may be committed |
| `tools/data/geo/queens_2002.geojson` | Generated. Every layer but streets and land use, plus sources and 2002 street names per area |

Layers: streets, playable boundaries, residential and commercial blocks, landmarks, story
locations, substory locations, transportation, arrival and departure points, reference
locations. The project has a spatial bookmark for each of the six areas.

## Commands

```sh
tools/ttb.sh qgis validate   # no QGIS needed; part of tools/ttb.sh check
tools/ttb.sh qgis export     # after any layer change; no QGIS needed
tools/ttb.sh qgis scrub      # after saving the project in the app (removes your account name)
tools/ttb.sh qgis project    # rebuilds the project's layers and styles; replaces GUI styling
tools/ttb.sh qgis fetch      # refetches streets and land use (network only)
```

## Editing

Edit in QGIS and save the layer edits: they go straight into the GeoJSON. QGIS rewrites the
whole file in its own order, so keep one layer's edits to one commit. Then run `export`,
`scrub` (if you saved the project) and `validate`. Every feature needs:

| Field | Values |
|---|---|
| `id` | Unique, stable, `prefix:name` |
| `area` | `whitestone`, `flushing`, `astoria`, `long_island_city`, `jackson_heights`, `jamaica`, `malba` |
| `kind` | What it is (`landmark`, `rail_station`, `playable_boundary`...) |
| `basis` | `canon` (the story bible names it), `design` (chosen for the game), `source` (from a dataset) |
| `source` | A key in `sources.json` with `committed: true` |
| `verified_2002` | `yes`, `no`, `fictional`, `changed` (differs today; say how in `note`) |
| `note` | Anything a reader must know before trusting it |

`yes` and `changed` need a source marked `shows_2002`: the source itself, or an `evidence` field.

## How far to trust it

- **Streets and rail are 2002's**, from Census TIGER/Line 2002: period names and connections.
  Positions can be off by tens of metres, so don't trace kerbs from them.
- **Boundaries** are the story bible's (James approved them 2026-12-23), drawn as straight fits
  to today's streets. LIC's waterfront is today's shoreline.
- **Land use is today's** tax lots (NYC PLUTO), summarised by tax block. Each block says how
  many of its lots were built after 2002. A block's outline is drawn around its lot centres.
- **Most points are placeholders** placed by street or address. Their `note` says so.
- **Basemaps** are online only. The 2001-2002 city aerial (Queens flown April 2002) is the best
  check available; it needs a connection and nothing from it is stored here.

Known 2002 differences already flagged: the Pepsi-Cola sign stood on the bottling plant roof;
Gantry Plaza State Park was only its first section; AirTrain had not opened; Gantry's ferry
terminal and the game's bus route numbers are unconfirmed.

Whitestone's north edge is 12th Avenue in both the bible and the game (James, 2026-12-24).
TIGER/Line 2002 names the line at the game's 12th Road "12th Ave" and the one above it
"11th Ave"; the game follows OpenStreetMap's names.

## Licensing

The repository is public. Census data is public domain. NYC PLUTO is NYC Open Data, which
states no use restriction and gives no warranty. The boundaries and Whitestone's game places
derive from OpenStreetMap (ODbL: credit "© OpenStreetMap contributors", and share changes to
that data under ODbL). Named points were placed using Overture's places and infrastructure
records. MTA maps, Municipal Archives tax photos and anything marked `committed: false` are
for looking and citing only.

## Game coordinates

Whitestone's built places are converted from game tiles (2 m, grid rotated so 150th Street
runs up the screen; see `tools/osm/osm_to_blockout.py`). The game squares and compresses the
streets, so those points are approximate on the ground. Compression elsewhere is chosen per
area when it is built (ADR 0032, PR 57).

## Not checked yet

- The project was built and reopened with QGIS 3.34 on Linux. It has not been opened in
  QGIS 3.44 on the Mac.
- The online basemaps have not been loaded.
- The boundaries have not been checked against the 2002 aerial or the 2002 streets by eye.
- No 2002 parcel or storefront data was found. NYC's 2002 orthophoto download
  (data.cityofnewyork.us, `jpib-dv6s`) was not fetched.
