# ADR 0053: QNS02 traffic, local sound and boss facing

Status: Proposed (2026-12-31)

## Decisions

- Traffic is data per map (`data/traffic/<scene>.json`), attached at runtime by
  `QueensStreet`, reusing `TrafficDirector`. No scene is edited by hand.
- Neighborhood sounds are `LocalSound` nodes saved by the builders. They belong to the scene,
  so leaving it stops them.
- Boss art is wired by character id in `BossArt`, not in the generated `.tres` files. A sheet
  marked `faces_left` moves that fight's enemies to the right and mirrors the party, because
  the supplied renders must not be mirrored.

## Consequences

Regenerating challenge or Gantry data keeps the art. A boss fight reads mirrored next to
other fights until right-facing party art exists or James prefers mirrored bosses.
