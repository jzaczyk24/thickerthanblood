# 0052. Gantry Plaza is eight fixed screens, gated by the four free nights

- Status: Proposed
- Date: 2026-12-31

## Context

James approved the Gantry Plaza art package (GP01): eight 640x360 painted screens at three hours,
three battle plates and four cinematic backgrounds, with its own reference project for geometry.
The finale needs a point of no return that ordinary midnight exploration cannot trigger, and a save
that survives it. The four free-night sequences that lead to it are not built yet.

## Decision

- Each screen is one `GantryPark` level (a `NeighborhoodLevel`), generated from `GantryParkPlan`
  (floor rectangles and doorway pairs) by `tools/build_gantry_park.gd`. The camera holds the whole
  plate. The painted floor is the only walkable ground, so no occlusion layers are needed: feet
  never go behind a painted structure.
- The hour is not stored per screen. It is night once the gate is open, otherwise the story flag
  `gantry_time`, otherwise day. The development menu can override it.
- The crowd is the LIC cast through `PedestrianDirector`, narrowed by a new `cast` list per hour.
- `GantryGate.ready()` needs all four `free_night_*_done` flags and no `gantry_won`. Only then does
  the transfer bridge clear its civilians and show the confrontation, behind a yes/no.
- Confirming writes the normal save and a second copy (`<save>.before_gantry`) before the finale
  starts. A failed save starts nothing.

## Consequences

The free-night sequences only have to set their flags. Until they exist the finale is reachable
only from the development selector. Changing geometry means editing the plan and rebuilding.
