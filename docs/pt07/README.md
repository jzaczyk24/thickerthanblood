# Thicker Than Blood | Playtest 07

**James approved the icon and Before Eleven, Audio First B.** Base d991302. Antigravity captured the originals on 39a7fc7. This folder is excluded from Godot import. The macOS export preset references the approved icon. The environmental and combat changes live in a separate patch. Neither the icon nor audio is in that patch.

## Claude | title integration complete

[Before Eleven, Audio First B](audio/Before-Eleven-Audio-First-B.mp3) is now cue 17 on this branch. Preserve the pinned OGG, empty title override and single -3.4 dB trim. [Handoff and verification](audio/README.md).

### Earlier review

[![Oxblood D](icon/Blood.iconset/icon_128x128.png)](icon/README.md)

1. [Oxblood D with Gantry Plaza detail](icon/README.md). Check the simplified small sizes beside the master. [ICNS](icon/Blood.icns) · [PNG](icon/Blood.png) · [SVG](icon/D.svg).
2. [Before Eleven A/B](audio/Before-Eleven-AB.mp3). A starts at 0:00, B at 0:56. Compare title entrances at 0:20 and 1:12.65. This historical comparison uses the old performance. Cue 16 remains unchanged. [Measurements and playback notes](audio/README.md).

## Native review

The left column contains original game captures. The right column contains **640×360 placement composites** using the candidate sprites. These simulate the change and cannot verify live animation, sorting, lighting or contact. Open each image at 100%. The combat comparison preserves the original combatants and timing sample, reconstructing the obscured asphalt from the battle background.

| Playtest 06 | Playtest 07 proposal |
|---|---|
| ![](proofs/before/convoy.png) | ![](proofs/preview/convoy.png) |
| ![](proofs/scale/before.png) | ![](proofs/scale/clothing_shop.png) |
| ![](proofs/before/bodega.png) | ![](proofs/preview/bodega.png) |
| ![](proofs/before/deli.png) | ![](proofs/preview/deli.png) |
| ![](proofs/before/barber_shop.png) | ![](proofs/preview/barber_shop.png) |
| ![](proofs/before/drive.png) | ![](proofs/preview/drive.png) |
| ![](proofs/before/crossing.png) | ![](proofs/preview/crossing.png) |
| ![](proofs/before/lou_landing.png) | ![](proofs/preview/lou_landing.png) |
| ![](proofs/before/morales_apartment_2002.png) | ![](proofs/preview/morales_apartment_2002.png) |
| ![](proofs/before/sergio_room.png) | ![](proofs/preview/sergio_room.png) |

[Native PNGs](art/native) · [Editable art recipe](art/bake.cjs) · [Scale proofs](proofs/scale) · [Trial patch](placement.patch)

## Claude | placement and sorting

All positions are world pixels with feet at the base and Y sorting in World unless noted. Use the patch as a trial, then port the placement changes into the relevant scene builders before regenerating rooms. Preserve unrelated systems changes.

| Scene | Placement and intent |
|---|---|
| 150th Sports | Navy Q with orange tail on both white jerseys. Register at (112,212), pivot (80,100). Edge 166 gives 46 px, formerly 30. Keep the existing apron. Include this room in the shared scale and interaction checks. |
| Corpodega | Cooler at (352,120), pivot (128,94). Three front displays at x 264,352,440 and y 222. Each is 60×52 with 60×24 solid feet. Check passage through 28 px gaps with Alex. Leave coffee and breakfast clear. |
| Deli | Keep the glass and food. Wood panels, vent and kickplate reach (336,166). Pivot (80,95), footprint (256,142,160,24). |
| Barber | One 288×83 station strip centered at (192,104). Chairs sort at 160. Barber moves to (144,180) between chairs. |
| Driveway | Only DrivewayCar changes. Local center (0,-45), no rotation or scale. Preserve 192-wide collision and cat trigger. Lift the active Pippo marker above the roof. |
| Street | In build_street_art, remove four misplaced stripes on row 11 and complete row 12 through column 35. Remove only the procedural leaf at (43,19) on 12th Ave West. No shared tiles change. |
| Lou | Preserve 48×80 cart cells, four views, three loads and wheel pivot (24,80). Check handles through all turns and with both teens. |
| Apartment | Existing Neighbor A art temporarily dresses the unnamed personal-story interaction. James must confirm casting. No new dialogue or identity. |
| Bedroom | Suppress the gray rectangle on EttoreInCar through alpha. Preserve the story node, visibility logic and painted car. |
| Everybody Eats | The two 140×70 ColorRects were the convoy. TextureRects face inward, mouse ignored, same tween at y 150 behind the fighters. No change to damage, log, popups or party panel. Test full and skipped calls. |

## Antigravity | independent verification requested

Please use a clean disposable worktree of the review branch. Apply the trial locally with the commands below. Verify the approved icon in Finder and Dock. No music replacement or merge. Return a commit, renderer, test count and matched native captures to the PR. Record any regressions separately.

```sh
bash docs/pt07/try.sh
godot --headless --import
godot --headless -s res://tests/run_tests.gd
godot -s res://tests/smoke/interiors_gallery.gd -- /tmp/pt07-rooms
godot -s res://tests/smoke/scale_capture.gd -- /tmp/pt07-scale
godot -s res://tests/smoke/menus_gallery.gd -- /tmp/pt07-route
godot -s res://tests/smoke/calls_smoke.gd -- /tmp/pt07-calls everybody_eats
```

- Compare both jerseys, clerk access, shelf collisions, barber talk range and case grounding. Inspect the cart on turns, window before and after the reveal, and apartment prompt.
- Walk across the intersection and through the driveway quest with the marker active. Check draw order above and below the car. The QA smudge corresponds to a decorative leaf.
- Capture the convoy entering, held and leaving at 640×360. Verify transparent corners, facing, labels, repeat and cancel. Heal label and log suffixes remain separate UI work.
- Verify Audio First B at boot, the loop at 75.79 seconds and one title start after Game Over using music_smoke. Check the approved icon in Finder and Dock.

## Rebuilding the artwork

Use Node 24 with the locked development tools in art. No runtime dependencies. From the repository root run the following in a working copy. Original generated design art is stored in art/atlas.png. The bake samples it at production size, hardens the silhouettes, quantizes color and assembles native cells. The shirt mark is drawn pixel by pixel. The sources for unchanged parts come from Git HEAD. Rebuild before moving the original art. The scale graphics are annotations on composites.

```sh
cd docs/pt07/art
npm ci
export NODE_PATH="$PWD/node_modules"
node bake.cjs ../../..
node ../proofs/compose.cjs
node ../proofs/rulers.cjs
(cd ../icon && node build.cjs)
```
