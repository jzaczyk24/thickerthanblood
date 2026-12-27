# Whitestone 06 | Art and sound review

Open [Review.html](Review.html) from the checkout in a browser. The page works offline. For the first decision, compare the left and right halves of each row below. Then inspect [Mom at the drawer](morales_house/contact.png), [the board](morales_house/board_detail.png) and [the transfer](pizzeria/counter_detail.png).

![Previous and proposed stages for the Morales kitchen and Jimmy's](Comparison.png)

[Corpodega](bodega/after.png) and [Juniper Valley](juniper_valley/after.png) are wired into the Playtest 06 branch for review. See the [shop handoff](../ART_REQUEST_ROOMS.md#shop-handoff-for-claude). Their stills use layered composites and their clips use the Godot review rig.

**Original review build** · Godot 4.8 stable, main at 710a0df. These are staged alternatives. The active game still uses its approved originals. The room images are Godot Image composites of real animation cells and proposed layers. The previous views reconstruct the prior art with comparison casts. Neither column is a capture of a live story scene. The clips interpolate waypoints at 15 fps. The first two include new contact actions. Others demonstrate approach, pause and exit. The separate walk stage tests collision with the game's player scene.

## 01 | Scale and placement

All lengths are room-local pixels from top left, positive y down. Keep the 640 × 360 camera, field scale 1.25, vehicles 1.6 and battle scale 1. The actual idle textures gave adult Sergio and Alex 63 visible rows, 79 after nearest sampling. Young Sergio gave 61 and 77. See [measured cells](actors.json). No changes to the brief's target bands.

| Landmark | Previous | Proposed | Target | Result |
|---|---:|---:|---:|---|
| Garage opening | 188 | 98 | 92–104 | PASS |
| Sink and stove | 84 | 43 | 39–46 | PASS |
| Plank seat | 53 | 23 | 19–25 | PASS |
| Kitchen dining surface | 80 | 35 | 32–38 | PASS |
| Jimmy’s service edge | 33 | 46 | 43–51 | PASS |
| Jimmy’s two tops | 48 wide | 76 wide | 68–84 | PASS |
| Clothing control ledge | 30 | 30 | 43–51 | REWORK |

[rooms.json](rooms.json) carries all 31 individual measurement records, previous values where available, references, cast positions, actor routes, interaction targets and proposed solids. 30 fit the numerical bands. A PASS covers only the specified edge. Review the 14 rooms in play before signoff. The approved clothing shop stays intact for comparison. Display extents for mirrors and racks are observations with no assigned target band.

For each room use `assets/environment/pt06/<id>/back.png` and the corresponding object PNGs. Aseprite sources live under `source/art/pt06/rooms`. Draw at `base - pivot` with sort key `sort_y`. Rectangles are x, y, width, height. Empty footprints are decorative. Include `solids` and the existing architectural walls. Hidden state layers only appear at their scripted beat. The extra contact rectangles are independent of door or talk triggers. Use the object list as a replacement layout for the candidate room, avoiding a second copy of the old collision. Keep save identifiers.

In `tools/build_prologue.gd`, give the selected rooms a native path through `_backdrop`. Load the standalone PNG at (0,0), uncentered, scale one, nearest filtering. Bypass both the 1182 × 665 atlas crop and the old UV conversions for foreground and memory pieces. Rebuild masks from the native layers. Keep the paired-sheet path for other rooms. Check old light, shadows, cutaway offsets, quest triggers and scripted walks individually. Smaller rooms center in the viewport, and a 384 px room scrolls vertically by at most 24 px.

* **Morales.** Chair bases (157,316) and (277,316) support the board at y293. The board draws at (127,283) and sorts at 318. Relative to story base (217,318), its top left is (−90,−35). Dad moves from (105,319) around the north side to the right end. The still uses (329,320). Keep the board fixed. Sink at (338,131), drawer at (406,137). Mom steps from x322 to x379. Keep Sergio left at (308,191) during the reach. The memory still suppresses the chairs and plank. Restore them together afterward. Review the separate shoes and fridge poses.
* **Jimmy’s.** Base (320,148), working edge x269 to 391 at y102, clerk (320,122), service trigger (320,171), closest tested standing point (320,179). The approach stops 8 px south of the trigger to clear the apron. Keep the exit at (320,378). Serve across the gap using clerk and customer frame pairs 0/0, 1/1, 2/2, 2/3. The stage clips the clerk below the ledge and extends the lower pass by 7 screen pixels for contact. Bake that localized reach into a foreground hand layer if adopted. Keep the actor scale fixed. Tops remain centered at x128 and 512, y272. Reserve the occupied sweep [60,197,52,77] and the pulled chair sweep [555,207,47,74]. Switch the regular layer and its footprint together. The free still removes him.

## 02 | Remaining rooms

| Room | Handoff and open checks |
|---|---|
| Malba | Use the separate towel, grocery, keys and plate layers. The base retains painted crockery. Inspect for duplicates. Rebind the mirror glass to [502,84,41,77] and check reflections, phone walk and both years. |
| Alex | Use the drawer and window masks. Hide laundry during the news. Seat x518, 557 and 596 at y295–296. Verify the sit transition and knees. |
| Sergio | The desk tape and closet bag detach independently. Keep the car visible. Confirm the reach, drawer and bag sequence against dialogue. |
| Bakery and landing | The case and cart or fridge reference are separate. Replace the reference with the moving prop. Check the loaded turn, stair mask and return trip. |
| Corpodega | Keep the existing service trigger and shelf bases. Coffee, breakfast and trays are separate layers. Tuna stays at the clerk. |
| Juniper Valley | Check the register, grill and cold case with both party members present. |
| Other shops | Leave clothing unchanged. Check the barber seat and mirrors. Use the nearest_feet approach in the deli and electronics shop. Check followers and back-to-front occlusion. |
| Apartment | Preserve the partition, closet, TV and crucifix. Prove visibility and clearance during entry, interaction and return. |

## 03 | Street and cast

[Street coordinates](street.json) distinguish map pixels from facade-local coordinates. [Corpodega](corpodega.png) is exterior concept art. Its entrance faces north. [Juniper Valley](juniper.png) has separate facade and door layers. The lettering and prices are drafts.

* Driveway routes were tested against the west avenue map with the player footprint. Turn both runners at y608. Earlier turns hit the houses. Place the elder at (1700,902), behind the car and beside the gate. His separate approach ends at (1818,810). Confirm the animated walk, cue, gate and visibility on reload with the quest active.
* Use the independent delivery, neighbor, sweeper and ball kid actions with the door, leaves, trunk and ball. Use the [eight-second porch study](porch.mp4) for the paired gestures and dog stop. Keep the three actors independent. The static terrier prop is an alternate. Final civilian timing and outdoor trigger checks remain open.
* [Cast](cast.png) and [grayscale](q14_value.png) show the first pass. Keep the Seller binding for young Darius. His actions are for the stoop, with limited directional poses. Keep the prior walking fallback for any missing direction. Remove the exterior clock in the builder. Q14 has watch and drive poses. Test the existing old man's cane and walk in scene.
* For the three enemies, use the matching `assets/sprites/pt06/*.frames.tres`, portrait and height 64. Use `idle_e`, `pose_windup`, `pose_strike`, `pose_hit` and `pose_defeat` at the existing timing. The two-enemy [layout](battle_base.png) uses real combat nodes with local resource copies. HP bars clear the five tested frames. [Label extents](battle.json) show a risk at y162. Tough Guy A's name ends at x198, inside his x191–229 silhouette bounds. Adding OPEN takes its left edge to x113, across B. Check actual text pixels and telegraphs before adoption. No combat UI or timing changes here.
* The 20 action and battle sheets use 48 × 64 cells with (24,64) foot pivots. Source specs, tag order and per-frame milliseconds are in the sprite specs and export JSON. Editable Aseprite cels were serialized and read back independently. Godot generated the resources and validated all 22 specs including two existing sheets. The desktop Aseprite export round trip is still pending.

## 04 | Sound

**Claude handoff · 26 December 2026**
James approved [Opening A, Warm Keys](listen/150th-Warm-Keys.mp3) and [the entire victory and Results mix](listen/On-Sight-Victory.mp3). This supersedes the audio choices in #75. In #76 keep the existing morning, victory and bed defaults. Remove the pending A/B question from project state when updating the integration branch. ID 19 is the unused legacy prototype retained for compatibility. Do not select it for the opening. The alternate Logic take remains local.

[Kitchen preview](listen/kitchen_A.mp4) · [Normal](listen/normal.mp3), [immediate](listen/immediate.mp3), [long hold](listen/hold.mp3), [escape](listen/escape.mp3) and [street](listen/avenue.mp3) are offline mixes. [Phone and tapes](listen/phone.mp3) is a Godot Master capture with the actual V3 manager, room bus effects and prologue SFX. The [event log](listen/phone.json) includes measured channel RMS. Both tapes start right-only and recover stereo. The short house returns are diagnostic checks outside story order.

| Approved key | BPM | 48 kHz frames | Integrated LUFS | Playback |
|---|---:|---:|---:|---|
| kitchen_keys | 90 | 1,024,000 | −21.96 | Loop from 0 |
| ordinary_win | 96 | 480,000 | −16.65 | Once |
| results_bed | 96 | 960,000 | −22.76 | Loop from 0 |

The [manifest](../../assets/music/pt06/cues.json) retains IDs 18–21. V3 originals remain intact. Use unity trim initially. On Sight measured −16.74 LUFS, 150th Street −16.78 and Under My Roof −16.19. [Levels](listen/levels.json) includes the seam differences and four effects. [Music capture](listen/bus.json) records actual encoded playback through Music at a 44.1 kHz device mix rate. Seconds are elapsed test time. Counts include mixer block padding. The bed ran for over three cycles. Audition the intro boundary on the target device.

1. Start `kitchen_keys` at first control. Crossfade to full 150th Street over 0.4 s at Alex. Keep it through errands and fade into the drive.
2. Bring Under My Roof in over 0.4 s on arrival. Try −4 dB beneath the phone and keys. Fade out over 0.5 s before the stereo. Preserve both tape choices, 1.2 s volume rise, restoration of the left channel, 0.9 s fade and click. Leave the pause, news and packing quiet.
3. Return the house cue with the bag. Cut at the keys, restart in 2002, carry through Good Plates and the drive, then crossfade to Whitestone. Reserve the death take.
4. For an ordinary win preserve the existing return cue once. Play the opening immediately and schedule the bed at sample 480,000 only if Results remains open. Confirm cancels the pending bed and returns via the existing restore path immediately. The mock uses 20 ms in and 120 ms out. Bypass on escape, Gantry and story overrides. Check the actual transition with the approved exports.
5. Route the one-shot effects separately from Music. The street preview spaces them by 14–17 seconds. Defer near a quest meow, phone or click. Verify New Game, Continue, quick replay, controller dismissal and stereo balance with headphones.

The approved sources in `source/music/pt06` are 24-bit stereo WAVs and aligned lossless FLAC stems. The stems sum exactly to each master at unity. The opening uses the first 1,024,000 frames of the clean Logic bounce. The victory starts at 48 seconds and splits at 58 seconds with no overlap or gain change. Export OGG Vorbis at quality 8 and 48 kHz. The original MIDI mockups are superseded. The legacy render script now writes outside the checkout.

## Review commands

Run from the checkout using Godot 4.8. Brackets change rooms. Space switches paintings while retaining proposed collision. Escape leaves the walk stage. Run the same command headlessly to sweep every route.

```sh
godot --headless --import
godot -s tools/pt06/walk.gd -- pizzeria
godot --headless -s tools/pt06/verify.gd
godot --headless -s tools/pt06/walk.gd
godot --headless -s tools/pt06/street.gd
godot --headless -s tools/pt06/battle.gd
godot --headless -s tools/pt06/measure.gd -- /tmp/pt06/actors
godot --headless -s tools/pt06/review.gd -- /tmp/pt06 clips
godot --headless -s tools/pt06/phone.gd -- /tmp/pt06/phone.wav
godot --headless -s tools/pt06/bus.gd
bash tools/ttb.sh validate
```

The capture commands refresh their corresponding review files. The numbered clip frames go to scratch. The measured overlays, detailed pose stills, HTML and encoded preview media are snapshots.

## James’s writing list

* Mom needs a repeat response after the heels exchange. Keep the garage hint and one-time memory priorities.
* Approve the existing news timing after the mechanical click and 1.6-second pause. No new dialogue was recorded.
* The tuna costs $1. Write the waiver for players short of the full amount. No partial charge.
* Approve or replace the storefront lettering, specials, prices and notices before shipping.
