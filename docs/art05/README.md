# Whitestone 05 | Art review

Based on 1d57513. Review composites are built from the game art and scene geometry. They are offline proofs. No gameplay, save, map, shop UI or dialogue code changed. Importing this branch immediately changes the four existing storefront textures and makes NPC faces available to dialogue lookup. Select the reviewed pieces before integration.

## Review order

1. [Brothers](party2.png) and [full party](party4.png), then [one](party1.png), [three](party3.png), [Status](status.png), [Equipment](equipment.png) and [controls](devices.png).
2. [Two-person results](victory2.png) and [two level-ups](victory4.png).
3. [Ruler](lineup.png), [landmarks](landmarks.png), [clothing](clothing_shop-checks.png), [pizza](pizzeria-checks.png), [awnings](jimmys.png).
4. [Pinche Gato](pinche-gato.png), [driveway scale](driveway.png), [reactions](reactions.png), [all locals](locals.png), [chairs and turns](poses.png), [Pippo](pippo.png).
5. [Three call studies in motion](backup.gif). The opponents are visual stand-ins. The lower strip labels each study.

[Manifest](manifest.json) uses native pixels. Coordinates start at top left, with positive Y down. Actor and prop anchors are foot or bottom center. Files ending in @3x are nearest-neighbor inspections. The two proof directories with .gdignore stay outside the game import.

## Menu and results

Use assets/ui/field. The StyleBoxTexture resources have six-pixel margins for panels and two for tracks. Stretch the center, preserve corners, draw fills inside the two-pixel inset. Use a separate cursor and tint the active label gold. Disabled rows need a reason from the current game state. Menu uses Start, Map uses the top button. The help area above the party is optional.

Use ui.rows entries as [left, centerY, faceSize] indexed by party count minus one. Leave the bottom-right plaque above the party border. Portraits follow the four CharacterData paths in manifest order. Substitute the sibling 128 directory above 64 px. Tina uses EMS focused in both menus and battle. Civilian dialogue is unchanged. Existing art is untouched.

Menlo, fixture values, example prices, sample gear, unlocks, XP threshold of 600, level gains and the full Alex name are for layout testing. Bind names, currency, time, progression and rewards to live data. The bars show HP, SP and current-level XP. After a level-up the after bar shows carryover. Use the actual threshold on each side. Additional rewards need scrolling. The rendered examples are not backgrounds.

## Interior review

The six shop folders in assets/environment/whitestone/interiors follow the scene IDs. Place back.png at the origin at 1x. For sorting, instance each prop at its base with offset minus pivot. The foreground composite is a mask/reference alternative to the individual props. Drawing both doubles the art. Keep the original collision bodies, counter apron, clerk and entry anchors. Hide only their old visuals. The checks show the door, an occlusion sample and a service approach. Marks show red footprints, cyan sort edges, gold counter top and green clerk, customer sample and door anchors. Service samples are proposed feet positions, not interactable origins. Keep the 64 px exit aperture. Check reach, mirror reflection and occlusion inside Godot before accepting.

| Current room | Finding | Action |
| --- | --- | --- |
| Clothing | Mixed | The clerk is small and the 16 px rails read as strips. Check the taller rails and mirror with the existing walk lanes. |
| Pizzeria | Mixed | Keep the 384 px service span and both 48 px tables. Review the case and register against the clerk. |
| Corpodega | Mixed | Preserve all three 24 px aisle footprints. Check the nearest shelf for occlusion. |
| Deli | Too small | Replace the 24 px display with a raised case. Keep the urn clear of the clerk. |
| Barber | Too small | A 28 px chair is narrower than Sergio. Art overhangs the footprint by seven pixels per side. Check the gap by the barber. |
| Electronics | Too small | Keep the shelf base and raise the CRTs. |
| Morales apartment | Mixed | Existing 40 px table is plausible. The closet and cabinets at 28 and 24 px read short. Leave intact pending review. |
| Morales and Malba kitchens | Too large | Compare the stove and sink with the belt line. |
| Sergio and Alex bedrooms | Too large | Compare desk and dresser edges with the adult ruler. |
| Bakery | Too large | The case obscures most of an adult at its rear. |

Both adult south idles have 63 visible rows, about 79 px at 1.25x. Approximate eye, belt and relaxed hand heights are 61, 37 and 29 px. A resting hand is below the 40 px top. Confirm the reaching pose separately. No extra camera zoom was evident in the inspected files. The prologue backgrounds map 1182 by 665 into 640 by 360. Audit strips use the scene spawn followed by two ruler placements on the raw paintings. They omit scene patches, sorting and collision. Preserve the approved originals. Claude still needs to confirm live camera transforms and hand and seat contact.

The three legacy freddys texture paths and modules/red_awning.png retain their filenames. Blank masters and transparent lettering sit beside them. The small fronts read JIMMY'S, the long side and interior read JIMMY'S PIZZA. No additional window name was visible. Public strings with straight and curly apostrophes remain with Claude. Keep the internal destination key.

## Residents and pets

Use the SpriteFrames files and manifest for actual facings. Map cells are 48 by 64 at 1.25x, with pivot (24,64). Rows run E, SE, S, SW, W, NW, N, NE. Empty cells are intentional. The old man's ninth row holds pose_laugh. Walk columns 1 through 4 play at 8 fps. Check cane continuity and foot slide by hand before release. The seated trio includes the chairs, scaled for 40 px spacing. Suppress the existing chair visuals and keep collision. Q14 east is a profile for the vehicle window, requiring an interior mask. Check the pointing hand and the two anger poses at 1x. Talking faces are 128 square. The 1990 hockey speaker is in prologue/128. Silent neighbors have no face files.

Pippo uses one 32 by 24 region at a time. Crop the texture before assigning it to Pet. Use the existing mutually exclusive quest gates. The driveway proof uses the original car and relative kitten offset. The three ground colors in the pose proof simulate asphalt, shadow and wood. Verify the actual porch and hand alignment in game. The only kitten texture references found in active levels are the two quest placements. Reserve the tabby portrait pair for an actual bodega outside Corpodega.

## Call for Backup

The three starter IDs match progression.gd. Use assets/combat/backup and manifest.backup. Each frame replaces the previous draw list. Position each layer at live anchor plus offset minus pivot. Phone frames replace Alex's combat pose briefly. Restore on clear or skip. Alex is the caller regardless of slot. The preview uses slot two and a two-enemy line from combat_scene.gd. Retarget line, target and ally indices for the current roster. Clip to screen rows 0 through 254. Timing is in milliseconds. Short lists index frames from zero. Gameplay owns the result once, including skip and failed removal. Never move a protected target based on previewTargetOffset.

Await Claude's approval of anchors, hit timing, phone hand and skip contract before Technical Difficulties, Bulk Pickup, Still Got It, Sound Check, Pending Litigation, Sunday Ride, A Friendly Conversation and Everybody Eats. The latter is the ultimate. No map paint until the southwest diagnosis, native crop, transform and inaccessible mask arrive.

## Rebuild and test

Editable sprite and furniture atlases and original awnings live in tools/art05/source. The editable layout, keying, lettering, frame assembly, room layers and animations are in tools/art05/build.cjs. Use a clean worktree, since rebuilding overwrites the exports. Run from the project root with Node and the macOS Menlo font.

```sh
npm ci --prefix tools/art05
node tools/art05/build.cjs
node tools/art05/check.cjs
godot --headless --path . --import
godot --headless --path . --quit-after 2 --script tools/art05/verify.gd
```

Inspect the printed Godot check count and errors. Godot 4.8 verified resources, dimensions, opaque backs, transparency, nearest filtering, named frames and baselines. The JavaScript checks compare enlargements, inspect portrait keying, validate sort anchors and check GIF delays, impact counts and HUD clearance. These checks do not cover live input, party state, collisions or real-time playback.
