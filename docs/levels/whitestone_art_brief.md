# Whitestone | Freddy’s corner

Claude, integrate one playable corner of 150th Street using the assets in this PR. Keep the rest of the level as is until James has walked the block. Start from a branch that includes this pack.

![640 by 360 composition with Sergio and Alex](../images/whitestone_corner.png)

Open `src/review/whitestone_corner.tscn` with F6. This static art study uses a wider sidewalk and a different corner entrance to show proportions, colors and layering. The PNG above is a native-size composition from the same placement data. The playable level has its own coordinates. Do not paste the study over the map or use the PNG as a background.

## The feeling

Whitestone is home. Someone swept this pavement this morning. Let warm window light, clean brick, maintained signs, a polished sedan and the odd maple leaf show it. Sergio should be able to spot Freddy’s before he reaches the door. Keep the path to the pizza counter legible without a debug label. Leave space for people to walk.

No litter, graffiti, decay, dirt overlays or blanket weathering in Whitestone. Flushing can carry commercial grime, pre-gentrification LIC industrial wear, and Astoria a little more wear near 31st Street. The bakery, props and parked car are design options, not historical claims about these addresses.

## First implementation PR

1. Read [the street notes](150th_street.md), [ADR 0004](../adr/0004-pixel-rendering-and-camera.md) and the current level builder. Keep the 640×360 layout, 32 px tiles, unit scale, nearest filtering and integer placement. Character art is 48×64, anchored bottom center. Keep whatever player work has already landed.
2. Add a separate decoration layer or instanced subscene for the corner. Preserve existing gameplay nodes and the physics of the solid tile layer. Cover or suppress placeholder **art** only inside the trial area. Check the two missing footprint cells at the southeast corner. Generating a new street scene can overwrite authored work, so keep the decoration source separate and make its inclusion reproducible.
3. Place `shops/freddys_east.png` with **centered off, top left (672, 1536)** relative to the street map origin. The 192×352 art spans six tiles across and rises four tiles above the footprint. Its right edge is x = 864. The sloped threshold meets the east sidewalk at approximately y = 1776. Check this visually against the door trigger at cell (26, 55). The artwork includes the low planter south of the entrance. Verify its relationship to the collision outline in debug view. Adjust the art placement or request an art revision if needed. Keep the trigger and return point fixed.
4. Use `street.tres` on a new visual TileMapLayer, source 0. Its atlas coordinates differ from the placeholder TileSet. Keep the existing ground data and crossings. Follow the actual curb, leaving the sidewalk at x = 27 clear. If it feels pinched, propose a local visual widening using the adjacent curb strip before changing physics. Avoid placing the sedan on top of a walkable path. Omit it from the playable pass if it would need new collision.
5. Add a few props at the edges. Establish a clear walk from the new-game spawn to Freddy’s and through the encounter south of it. Keep hydrants and poles outside the narrow lane. Props that can obscure the player belong under the existing Y-sorted world with origins at their bases. Anchor the tree at the trunk and the lamp at the pole. Keep surface marks and shadows below actors. The static study uses explicit positions and draw order for inspection only.
6. Preserve existing interactions, labels under F3, combat, camera, save data and the pizzeria interior. Leave the neighboring business unnamed until James confirms it. Avoid redrawing the entire street or introducing global lighting in this pass.

## Asset index

Everything below is relative to `res://assets/environment/whitestone/`. All sizes are native pixels.

| Folder | Contents |
|---|---|
| shops | freddys_east for the map, freddys_corner for the study (both 192×352), freddys and bakery for straight fronts (256×224) |
| modules | sash, sash_ac, booth, display, door, red_awning, striped_awning, bread |
| props | maple, lamp_150, sedan, hydrant, mums, flag, mailbox, payphone, news_box |

The standalone door is 36×76. The lamp sign projects to the left, so place its pole around x = 45 within the 61 px art. The car faces south. No collision is embedded in the pack. The straight Freddy’s frontage already includes a flag.

### street.png and street.tres

Use zero-based (column, row). Rows 2 and 5 include transparent overlays. Use those above the relevant ground surface.

| Row | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
|---|---|---|---|---|---|---|---|---|
| 0 | slab A | slab B | slab C | ramp | east curb | south curb | west curb | north curb |
| 1 | road A | road B | yellow vertical | yellow horizontal | crossing vertical | crossing horizontal | stop vertical | stop horizontal |
| 2 | SE corner | SW corner | NW corner | NE corner | storm drain | manhole | leaves A | leaves B |
| 3 | red brick | gold brick | shaded brick | roof | coping | glass | grass | hedge |
| 4 | solid yellow | yellow dash | parking vertical | parking horizontal | double vertical | double horizontal | solid white | white dash |
| 5 | shade | dappled shade | mat | tree grate | planter bed | leaf curb | post shadow | wheel shadow |

## Acceptance

- Run Godot 4.8 import and the project suite. Use `godot --headless --path . --import` and `godot --headless --path . -s res://tests/run_tests.gd`.
- Walk north and south past the entrance without triggering it. Walk west into the door, buy a slice, exit at the existing return point and trigger the street encounter. Check that neither the canopy nor the car hides Sergio, and inspect the next building north for roof overlap.
- Capture matching 1280×720 views at spawn, at the door and south of the door with F3 off. Include one collision-overlay view at the threshold. Call out any interactions not exercised.
- Bring the playable result back for art review before expanding beyond this corner.
