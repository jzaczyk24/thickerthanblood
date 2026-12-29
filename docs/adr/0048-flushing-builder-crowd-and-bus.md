# ADR 0048: Flushing's own builder, ambient pedestrians and the Q14

Status: Proposed (FL01).

## Context

ADR 0038's street tables make small grayboxes. Flushing needs a full downtown: about 630 by
750 tiles, a multi-floor arcade, a crowd and a bus link.

## Decision

- `tools/data/queens/flushing.json` names `tools/build_flushing.gd`, which extends the common
  builder. It writes the street, the four arcade rooms and `data/neighborhoods/flushing.tres`.
  Edit the table or the builder, never the scenes.
- Scale: about 0.77 m a tile (the character scale). Main Street from Northern to 41st is 696
  tiles. Cross blocks are compressed: College Point to Prince to half, Main to Union to 0.6.
- Frontage nobody enters is drawn in code (`FlushingFrontage`) as visibly temporary geometry.
  Named storefronts without interiors are `StorefrontAnchor`s.
- Pedestrians are ambient `Node2D`s with no collision and no interaction, simulated only near
  the player (`PedestrianDirector`), with Low, Normal and High targets of 8, 16 and 28.
  Interactive people stay `Npc` nodes.
- The Q14 (`data/transit/q14.json`, `BusService`) is a level service: a boarding prompt at a
  pole and a spawn. A flag records that the brothers left the car at home.
- `Neighborhood` gains `interiors` (extra rooms of one place) and `marks` (map marks that are
  not places).

## Consequences

The world checker walks maps over 200,000 tiles on a 32 px grid. Flushing's walkability is
also checked by driving the player (`tools/measure_flushing.gd`).
