# Transit 02: scenic ride inserts

Art from `source/art/transit02/` (selected PNGs copied to
`assets/environment/transit/`). Routing, fares, flags, spawns and saves are
unchanged from [Transit 01](TRANSIT01.md).

- `TransitInsert` (`src/world/travel/transit_insert.gd`) plays one to three
  plates after a ride is confirmed. The destination is already set; the world
  is paused; confirm, cancel or menu skips everything; the arrival runs once.
- Plates, route badges and trips: `data/transit/presentation.json`. It is
  presentation only and is never saved. A missing plate or trip travels at once.
- Used by the Q14 (`BusService.ride`, all builds) and by the DEV subway,
  outdoor and Q44 choices (`src/dev/transit.gd`). The DEV pause menu's
  "Travel:" shortcuts have no insert.
- Headless runs travel at once (`TransitInsert.presents`).
- DEV arrivals stand the party side by side, as the Q14 does in Flushing.
- Preview: title screen, Development Slices, Transit sequences.
- Captures: `tools/capture_transit.gd`.

Not used: station halls are inserts, not walkable maps.

Use TransitCard for fare machines. Keep the fare and jackson_hall plates identical to their source copies in source/art/transit02/Review/art/.
