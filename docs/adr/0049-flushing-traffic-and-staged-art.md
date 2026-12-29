# ADR 0049: Local traffic in Flushing and art replaced by ID

Status: Proposed (FL02, James's brief of 2026-12-28).

## Context

Flushing's roads were empty. A borough-wide traffic simulation is more than the
slice needs, and art for vehicles, counters and street edges arrives after the
systems.

## Decision

- `TrafficDirector` runs four straight lanes on Roosevelt and Main, authored in
  `data/flushing/traffic.json`, only near the camera. The two axes take turns at
  one crossing. Vehicles are solid (James, 2026-12-29); they stop for the party and for
  walkers in the road, and walkers wait at the kerb for an approaching vehicle.
  Nothing about traffic is saved.
- Art is looked up by ID under `assets/environment/flushing/fl02/`. A missing
  file leaves a drawn or FL01 stand-in (`docs/flushing/FL02_PLACEMENT.md`).
- Street placement the game reads (reserved ground, stair keepouts, crosswalk
  shifts, edge pieces) is in `data/flushing/street.json`, not in the scenes.
- Flushing's builder names resource and node IDs from their paths, so building
  twice gives identical files.

## Consequences

Turning, more crossings and traffic elsewhere need new lane rules. A standing
queue blocks the way across its lane until it moves.
