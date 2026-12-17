# 0004: 640×360 integer scaling, physics interpolation, camera on physics tick

Status: Accepted (2026-12-16)

## Context
16-bit-inspired art needs crisp pixels and stable motion. 16:9 displays are the norm.
Movement happens on the physics tick (60 Hz) but many displays run faster.

## Decision
- Base viewport **640×360**, stretch mode `viewport`, scale mode `integer`, default
  window 1280×720 (2×; 3× at 1080p, 6× at 4K). **32 px tiles and 32×48 character
  frames**, so 20×11.25 tiles on screen, the same framing as before.
- 1 tile = 2 m in real-world levels, so 16 px per metre.
- Nearest-neighbour texture filtering; `snap_2d_transforms_to_pixel` on.
- `physics/common/physics_interpolation` on. The player moves in `_physics_process`; the
  camera follows in `_physics_process` with `process_callback = Physics`, and the
  engine interpolates both between ticks.
- The camera is its own scene in the level, given a `target`, not a child of the player,
  so cutscenes can retarget it. Level bounds use Camera2D's built-in `limit_*`.

## Consequences
- Windows whose size isn't a multiple of 640×360 get black borders. That is the
  intended look for integer scaling.
- Snapping to pixels can make slow diagonal motion step unevenly. To be checked on real
  hardware with real sprites (see known limitations).
- Twice the pixel density of a SNES game at the same framing, which leaves room for the
  detailed pixel art James wants. Placeholder art is still drawn on a 16 px grid and
  upscaled 2× by the generator scripts; real art replaces it at full 32 px detail.

## Update 2026-12-16 (task 8): stretch mode `canvas_items`
To render text, menus and portraits sharper than the world, the stretch mode is now
`canvas_items` (still integer scaling, base size 640×360). Everything is laid out in
640×360 units, but drawn at window resolution: at 1080p a 12 px font is rasterised at
36 px instead of being upscaled. World art is unaffected because it's nearest-filtered,
never rotated or scaled, and `snap_2d_transforms_to_pixel` keeps sprites on whole screen
pixels. The visible difference in the world is smoother camera and walk motion (screen
pixel steps instead of art pixel steps).

Rejected for now: rendering the world in a 640×360 `SubViewport` with UI in the main
window. It locks the world strictly to art pixels but needs scene changes routed
through a host scene. Revisit if mixed pixel sizes ever show up (for example a scaled
or rotated sprite); the switch is contained.

## Update 2026-12-16: from 320×180 to 640×360 (James)
James chose 640×360 with doubled asset sizes (tiles 16 → 32 px, characters 16×24 →
32×48), keeping the window at 1280×720 and the on-screen framing unchanged. All pixel
values doubled with it: walk speed 80 → 160 px/s (still 5 tiles/s), feet circle radius
5 → 10, interact reach 14 → 28.

Planned, not built yet:
- **Dynamic lighting, weather effects and high-resolution illustrated dialogue
  portraits** are later work, after the pizzeria loop. The goal they serve: someone from
  Whitestone recognises the place from a screenshot.

## Update 2026-12-17: character sprites are 48×64 (James)
After the brothers scale review (`src/review/brothers_scale_review.tscn`, PR 22), James
chose **48×64** frames for Sergio and Alex over 32×48: at 32×48 faces, ties and
watches broke into noise. Sprites anchor bottom centre, offset (0, −32), with the
origin at ground level. Tiles stay 32 px, and collision (feet radius 10), the interact
ray and world scale are unchanged. The next art pass draws 8 directions and walk
cycles at 48×64, keeping DirectionalSprite's `idle_<dir>` / `walk_<dir>` names and
step continuity. Placeholder NPCs stay 32×48 until they get real art.
