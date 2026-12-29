# FL02 | Roosevelt to Main

Art review candidate for James. Baseline 7cc7c42. Placement 2b6e792c. Tested in a separate checkout of systems 96fa2a02. No changes to builders, scenes, triggers, campaign saves or score.

## Review order

The review ZIP contains staged images using native game assets and a sampled HUD. Compare A-Pair, C-Pair and E-Pair from top to bottom, then D-Front-Off-On. Before means the same composition with the proposed layers hidden. The HUD, actor positions and traffic timing are illustrative. These are not captures from a signed build. A-Clear removes the departing bus. B-Staged shows the south sidewalk first, then the north side. The north pass groups the original shops for scale. The staged taxi is stopped at the crossing. Live yielding needs a gameplay check.

## Files for systems

All locations below are relative to assets/environment/flushing/fl02. The complete file list with native dimensions, bounds, pivots and durations is in source/art/flushing/fl02/assets.json. Positions are pixels. Bounds use x, y, width and height. Use nearest filtering. No new collision or triggers.

| Street slot | Top left | Dimensions | Notes |
| --- | --- | --- | --- |
| main_wall_north | 11232,14560 | 288×544 | Draw existing Main door above this |
| main_exit_apron | 11232,15104 | 288×128 | Service return occupies left 96 px. Tile and mat leave 192 px open |
| main_wall_south | 11232,15232 | 288×480 | Air conditioner and brick return |
| roof_south | 11872,17952 | 256×160 | Tile horizontally and clip the last 32 px wide partial repeat to the lot |
| roof_south_west | 10240,17952 | 256×160 | Five repeats |
| stop_roof | 18816,17952 | 640×160 | Single placement |

Use street/ with the above file stems. Keep the FL01 shelter. Suggested separate street/q14_curb at (18798,17898), left of the reserved box, and delivery_stack near (18451,17883) subject to checking paths. Sort below walkers. The current street list does not place these two accents. The other loose kit pieces are alternatives for builders. roof_masonry and roof_commercial tile horizontally. parapet_corner caps an end. awning_back repeats in X. vent_cluster includes its tar patch. wall_return and arcade_return are self-contained. arcade_threshold is already in the apron. Do not stack these over the assembled art. No foreground cuts on this pass except counter masks. Watch for repetitive AC units over the east roof run and the edge where the service wall meets the portal. Check the Q14 route display against the skyward edge of the frame when the bus moves.

### Traffic

Use traffic/traffic.json keyed by filename stem, as read by vehicle.gd. Include JSON in the export filter. Pivots are ground anchors. Body excludes the contact shadow. Axles are approximate artist marks along the indicated image axis. Keep systems footprints and 112 px lanes. The 18 requested views include the two distinct bus sides. sedan_burgundy adds four optional views. Both sedan colors require explicit selection in systems. Standard cars use mirrored broadside geometry with no legible text. Driver, fuel door and steering detail are unresolved behind dark glass. Check these at 2× before approval. No wheel frames yet.

### Arcade

Use arcade/ at the original counter bottom centers. Watches (240,224), phones (624,224), music (240,416), bags (624,416). Rear, props and front are 160×84 at (80,84). The original 82 px bags counter has two extra transparent rows at the top. Rear plus front reconstruct every visible source pixel. Draw rear, props, staff, front in that order. Staff stand 44 px above the bottom center. Use south, 48×64, foot (24,64) and map scale 1.25. Frames 0 through 3 idle, 4 through 7 reach, examine, lower and settle. Use per-frame ms from assets.json and stagger work cycles. The preview plays the whole row at 4 fps. It omits props. Keep the front above the feet.

Use floor_wear once at room origin under actors and counters. It contains the entry mat. entry_mat is the separate alternative. Select shopper and student for the initial browsers, both facing north at stops. Preview currently uses grandmother and reader. Verify approved waits before adding a pose. Family and porter unchanged. Service, court, basement and upstairs art remain gated by A through E approval.

## Sound

All beds are stereo, 48 kHz Vorbis, loop at zero. Use assets/audio/ambience. All events are mono, 48 kHz Vorbis, one pass in assets/audio/flushing/events. Masters are 24-bit FLAC in the separate archive. Start with systems priority, 0.8 s fade, second layer at −12 dB and third muted. The mock demonstrates artistic balance with independent fades and panning. It does not simulate zone priority or distance attenuation.

| Cue | Seconds | Starting gain dB | Decoded peak dBFS | Source |
| --- | ---: | ---: | ---: | --- |
| bus_stop | 45 | 0 | −18.5 | Diesel harmonics, filtered tire wash, air |
| main_and_roosevelt | 60 | 0 | −16.2 | Passing engines, synthetic voices, steps, no horn |
| subway_entrance | 30 | 0 | −16.9 | Low rail resonance and ratchet ticks |
| restaurant_exhaust | 30 | 0 | −22.5 | Fan harmonics and resonant metal |
| shopping_arcade | 45 | 0 | −18.8 | Synthetic chatter, rustle, plastic clicks and filtered noise |
| basement_restaurant | 45 | 0 | −17.8 | Ceramic resonances, synthetic chatter and kitchen wash |
| pool_hall | 45 | 0 | −13.8 | Felt roll and paired impacts |
| loading_court | 30 | 0 | −16.6 | Compressor and wheel transients |
| lirr_crossing | 40 | 0 | −15.2 | Elevated wheel joints and resonant steel |
| q14_depart | 6 | 0 | −6.7 | Door impacts, release and engine ramp |
| car_pass_01 | 4.3 | −4 | −11.4 | Project PT06 vehicle.ogg folded to mono plus synthesized motor |
| car_pass_02 | 5 | −4 | −10.9 | Synthesized lower engine and tire noise |

All remaining sounds are original seeded synthesis. PT06 brake auditioned and omitted. No sampled dialogue, radio or new music. Review A and B use identical V3 Cash Only excerpts. Q14 starts at 0 s, Main 9 s, arcade 20 s, return 36 s. Score and mock measure −22.2 and −22.1 LUFS. C isolates the sound layers at raised gain. Audition for artificial vowels in quieter rooms.

## Verification and outstanding review

Godot 4.8 headless playback passed two loop boundaries per bed and zero repeats per event. Decoded two-cycle analysis found worst bed DC below −95 dBFS, mono loss below 0.7 dB and seam step below −51 dBFS. Seam excerpts were auditioned. Full real-time listening on headphones and laptop remains open. The combined checkout passed 26 Flushing tests. No signed FL02 export was tested. The macOS graphics process aborted during application registration before producing frames.

For the signed review, walk A through F at Normal density. Record build SHA, input and sound. Hold at the stop for one minute, check the westbound exit, both sidewalks, vehicle yielding and the map at Main. Check triple-zone priority, the four work cycles, service and stair cues, rapid exit and return, one screen either side of Main, follower recovery, and the Whitestone round trip. Confirm no duplicate actors or audio and campaign save isolation. Review native size and 2× before promotion.

## Source

Original generated atlases, Aseprite sources, native layers and metadata live in source/art/flushing/fl02. From repo root use Node with sharp 0.35.6 and run export.cjs with an existing review directory argument. MOTION=1 pipes the staged 640×360 RGBA sequence at 30 fps. layers.cjs rebuilds Aseprite files from the exports and will overwrite manual Aseprite changes. Keep hand edits in a separate revision. The approved pedestrian sheets were not modified.

source/audio/fl02/render.py takes a master output directory. review.py takes that directory and an ffmpeg executable. Both use Python with NumPy and soundfile. Rendering also uses SciPy. Reimport with Godot after rendering, retaining the committed loop settings.
