# 0034: Aseprite is the source of pixel art; exports are committed

Status: Accepted (2026-12-23, production toolchain sprint)

## Context
Sheets were hand-placed PNGs with hand-made SpriteFrames, and fixes were pixel-shifting
scripts. CI is Linux and has no Aseprite, whose licence forbids shipping the binary.

## Decision
- `.aseprite` files under `source/art/` are the editable art, one JSON spec beside each.
- The Aseprite CLI exports a sheet and JSON to `assets/sprites/`; both are committed with
  a hash lock. A GDScript builds SpriteFrames from the JSON: no importer addon.
- Validation reads only the exports and hashes, so it runs without Aseprite.
- Existing art is not moved or replaced. A character switches to its pipeline export only
  when James approves.

## Consequences
- Changing art means exporting on a machine with Aseprite and committing the result.
- CI detects a stale or hand-edited export but cannot reproduce it.
- Two copies of adopted art exist until the old PNG is retired.
