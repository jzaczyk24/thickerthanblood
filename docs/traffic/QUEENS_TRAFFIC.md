# Queens traffic

Flushing's traffic system (FL02) laid on Astoria, Jackson Heights, Jamaica and Long
Island City. Malba and Gantry Plaza have none; 165th St in Jamaica stays pedestrian only.

**Directions are gameplay proposals.** None of the one-way or single-stream directions
below has been checked against 2002 street directions.

## How it works

- A map has traffic if `data/traffic/<scene name>.json` exists. `QueensStreet` attaches it
  at runtime; no scene is edited. Flushing keeps `data/flushing/traffic.json`.
- A table names its `neighborhood`; the director places a box (the street and its striped
  crosswalks) wherever a lane passes another street. No vehicle enters a box it cannot
  leave, so none waits on a crosswalk. Boxes that both axes pass take turns, each on its own.
- One centered lane per road, so a road carries one direction.
- Vehicles wait for the party, the walkers, and the stretch the leader has just walked that
  the followers have yet to cover.
- Past a road's end a vehicle is not drawn (it has gone behind the buildings).
- Skins, footprints and pass-by sounds are FL02's. Mixes are the supplied ones
  (`source/art/queens_polish_02/traffic/`). No map but Flushing has a bus bay.

## Lanes

| Map | Road | Way | Note |
|---|---|---|---|
| Astoria | 31st Ave | east | pilot |
| Astoria | 31st St | north | pilot, under the elevated between its columns |
| Astoria | Broadway | west | added; 8 px north of centre to clear the subway stair |
| Astoria | Steinway St | south | added |
| Jackson Heights | 37th Rd | west | pilot |
| Jackson Heights | 75th St | south | pilot |
| Jackson Heights | 37th Ave | east | added |
| Jackson Heights | 79th St | north | added |
| Jamaica | Jamaica Ave | east | pilot |
| Jamaica | Parsons Blvd | south | pilot |
| Jamaica | Hillside Ave | west | added |
| Jamaica | 168th St | north | added |
| Long Island City | 48th Ave | west | **replaces the pilot's 49th Ave** (below) |
| Long Island City | Vernon Blvd | north | pilot |
| Long Island City | 47th Rd | east | added |
| Long Island City | 11th St | south | added |

## Left empty

The brothers' parked car stands across the whole asphalt of each arrival avenue (30th Ave,
Roosevelt Ave, Archer Ave, 49th Ave), so those carry no traffic. This moves LIC's pilot
junction from 49th Ave & Vernon Blvd to 48th Ave & Vernon Blvd; 49th and Vernon still has
Vernon's northbound stream. Moving the parked car to the kerb (the street builder) would
open these roads.

## Checking

```sh
godot --headless --path . --fixed-fps 60 -s res://tests/run_tests.gd -- test_queens_traffic
godot --headless --path . --fixed-fps 60 -s res://tools/soak_queens_traffic.gd [-- <map>]
godot --path . --fixed-fps 60 --resolution 1280x720 -s res://tools/soak_queens_traffic.gd -- shots <dir> [<map>]
```

The test checks every lane against the built street (solids, parked car, subway stairs,
columns, bus stops, doors, spawns, the arriving car's path, road paint) and soaks every
signalled junction. The tool drives a party of four round each junction with real input.
