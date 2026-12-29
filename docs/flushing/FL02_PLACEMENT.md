# FL02 shared placement list

Version 1, 2026-12-29, systems side. Baseline: signed DEV FL01 build `7cc7c42`
(identical to `main` when this was written). All numbers are native map pixels,
x right and y down, 32 px to a tile. Art returns a matching list with
dimensions, pivot and preview. Resolve any mismatch here before painting.

Baseline captures (640x360, HUD on, seeded jumps, for reference only):
`tools/capture_flushing_fl02.gd`, copies in the project files under `fl02/baseline/`.

## Rules for every piece

- PNG with alpha, drawn 1:1. No scaling in the game.
- A piece is replaced by its ID: drop the file at its path and nothing else
  changes. A missing file leaves the FL01 art or code-drawn stand-in.
- No piece adds or changes collision. Footprints below are the game's.

## Camera and street measurements

| Item | Value |
|---|---|
| View | 640x360, centred on Sergio (320 left and right, 180 up and down) |
| Roosevelt, whole | y 17600 to 17952 |
| Roosevelt north sidewalk / asphalt / south sidewalk | 17600-17664 / 17664-17888 / 17888-17952 |
| Roosevelt lanes (112 wide each) | westbound centre y 17720, eastbound centre y 17832 |
| Main, whole | x 11520 to 11872 |
| Main west sidewalk / asphalt / east sidewalk | 11520-11584 / 11584-11808 / 11808-11872 |
| Main lanes (112 wide each) | southbound centre x 11640, northbound centre x 11752 |
| Crosswalks on Roosevelt | x 11488-11520 and 11872-11904 |
| Crosswalks on Main | y 17568-17600 and 17952-17984 |
| Stop lines | eastbound x 11472, westbound x 11920, northbound y 18000, southbound y 17552 |
| Parked car (DiStefano), for scale | 202x115 drawn (72x126 top-down art, turned, x1.6); floor footprint 192x90 |
| Party member | 48x64 cell drawn x1.25, so 60x80 |

Traffic drives on the right. Straight through only; no turns.

## Vehicles

Path: `assets/environment/flushing/fl02/traffic/<id>_<dir>.png`. Ground pivot is
the centre of the tyre footprint; it rides the lane centre. Shadow painted into
the sprite. Sizes are the most the lanes and the screen take; smaller is fine.

| ID | Directions | Side view (e, w) max | End view (n, s) max | Floor footprint (length x depth) |
|---|---|---|---|---|
| sedan | e w n s | 200x112 | 100x200 | 184x72 |
| taxi | e w n s | 200x112 | 100x200 | 184x72 |
| minivan | e w n s | 208x128 | 104x208 | 192x76 |
| delivery | e w n s | 240x144 | 108x240 | 224x80 |
| q14 | e w | 340x160 | none | 320x84 |

Return each file's opaque bounds and pivot in the art list. For the game to read
a pivot, ship `fl02/traffic/traffic.json`: `{"sedan_e": {"pivot": [x, y]}}`, in
pixels from the image's top left. Without it the pivot is the bottom centre,
half the footprint's depth up.

## Q14 stop (proof A, F)

| Slot | Node / key | World anchor | Facing | Footprint | Draw order | Clear area | Asset |
|---|---|---|---|---|---|---|---|
| Sergio arrival | `data/transit/q14.json` flushing `arrive` | (19056, 17904), was (19104, 17904) | south | 36x16 at the feet | sorted by feet | west path: x 18816-19040, y 17888-17928 | none |
| Alex arrival | follower, beside Sergio | (19108, 17904) | south | 36x16 | sorted by feet | with the above | none |
| Pole and prompt | `BusStop1`, `Q14Boarding` | (19152, 17944), unchanged | n/a | radius 3 | sorted by feet | 40 px round the prompt | current |
| Shelter | `RooseveltShelter` | centre (19264, 17901), 176x86 | north | none | under people | lane past the bench: y 17888-17912 | `fl02/street/q14_shelter.png` (optional, same size) |
| Bus at the kerb | q14 traffic actor | pivot (19200, 17832) | east | 320x84 | sorted by feet | kerb side clear | `fl02/traffic/q14_e.png` |

A modest camera lead cannot bring the north-side shops into view from the stop:
their foot is 304 px above the party and the view reaches 180 px. So the stop
relies on the roof edge, shelter, kerb and traffic.

## Arcade counters (proof D)

Room `arcade_ground` (896x576 px, room coordinates). Each counter keeps its
160x64 collision. Art canvases are 160 wide, bottom edge on the footprint's
bottom edge; they may rise above it as the FL01 stalls do (20 px).

| ID | Counter footprint (x, y, w, h) | Staff feet | Staff facing | Draw order |
|---|---|---|---|---|
| watches (was `jewelry`) | 160, 160, 160, 64 | (240, 180) | south | rear, staff, front mask |
| phones | 544, 160, 160, 64 | (624, 180) | south | rear, staff, front mask |
| music | 160, 352, 160, 64 | (240, 372) | south | rear, staff, front mask |
| bags | 544, 352, 160, 64 | (624, 372) | south | rear, staff, front mask |

Files, under `assets/environment/flushing/fl02/arcade/`:

- `<id>.png`: the counter behind the staff.
- `<id>_front.png`: the front mask, same canvas, drawn over the staff.
- `<id>_staff.png`: the staff, 48x64 cells with feet at (24, 64) like the
  pedestrians, a row of idle frames facing south. Say the frame count and timing.

The brief's "rear sprite" is read as the vendor drawn behind the counter front,
facing the customer. Say if a back view was meant.

| Area | Room rectangle | Rule |
|---|---|---|
| Centre aisle | x 336-528, y 96-544 | nobody stands here, at any density |
| Browser spots | (240, 262), (624, 262), (240, 454), (624, 454) | two browsers at Normal; one walks between |
| Prompt space, Roosevelt | x 352-512, y 496-576 | no art taller than the floor |
| Prompt space, Main | x 800-896, y 240-368 | same |

Doors (unchanged): Roosevelt 384, 544, 96x32; Main 864, 256, 32x96; stairs up
64, 32, 96x48; stairs down 736, 32, 96x48; back corridor 416, 32, 64x16.

## Street pieces (proofs B, C, E)

Path: `assets/environment/flushing/fl02/street/<id>.png`. Drawn above the FL01
ground and frontage and below every person and vehicle. Each rectangle is
top-left x, y, then width x height.

| ID | World rectangle | What it covers |
|---|---|---|
| main_wall_north | 11232, 14560, 288x544 | West of Main, north of the arcade door: bare roofs. The door front (256x210, foot at 11360, 15104) draws over its lower part |
| main_exit_apron | 11232, 15104, 288x128 | Paving under the Main door; keep the walk from the door to the sidewalk (x 11328-11520) plainly open |
| main_wall_south | 11232, 15232, 288x480 | West of Main, south of the door |
| roof_south | repeats along y 17952, 256x160 | Roof edge on Roosevelt's south side, Union to west of the arcade |
| stop_roof | 18816, 17952, 640x160 | Richer roof edge at the Q14 stop (replaces `roof_south` there) |

Door positions (unchanged): arcade front on Roosevelt at (10976, 17600),
Main door at (11360, 15104), each 48x12.

## Other FL02 art

None needed for guides or spawn markers: those are development overlays and are
left out of the signed build.
