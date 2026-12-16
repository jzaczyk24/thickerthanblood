# 0004: 320×180 integer scaling, physics interpolation, camera on physics tick

Status: Accepted (2026-12-16)

## Context
16-bit-inspired art needs crisp pixels and stable motion. 16:9 displays are the norm.
Movement happens on the physics tick (60 Hz) but many displays run faster.

## Decision
- Base viewport **320×180**, stretch mode `viewport`, scale mode `integer`, default
  window 1280×720 (4×). 16 px tiles, so 20×11.25 tiles on screen.
- Nearest-neighbour texture filtering; `snap_2d_transforms_to_pixel` on.
- `physics/common/physics_interpolation` on. The player moves in `_physics_process`; the
  camera follows in `_physics_process` with `process_callback = Physics`, and the
  engine interpolates both between ticks.
- The camera is its own scene in the level, given a `target`, not a child of the player,
  so cutscenes can retarget it. Level bounds use Camera2D's built-in `limit_*`.

## Consequences
- Windows whose size isn't a multiple of 320×180 get black borders. That is the
  intended look for integer scaling.
- Snapping to pixels can make slow diagonal motion step unevenly. To be checked on real
  hardware with real sprites (see known limitations).
- 180 px tall is a bit roomier than SNES (224 px at 4:3) once widened to 16:9; changing it
  later means revisiting tile sizes and UI layout, so decide before art production.
