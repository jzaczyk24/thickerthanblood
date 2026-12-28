# Whitestone | Interior and presentation review

[Before and after, 15 rooms](gallery/README.md) · [Measurements](gallery/measurements.json) · [Calibration](README.md)

James approved the proportions in #84 and chose Full Court Press. This candidate stacks on that branch, which itself stacks on #82. Keep the original sources in place. Candidate art lives in assets/pt08.

![Sergio's measured bedroom](gallery/sergio_room-scale.png)
![Clerk](gallery/clothing_shop-scale.png)
![Juniper Valley](gallery/juniper_valley-scale.png)

## Reading the proofs

Each pair uses the same entry point at 640 × 360. The headless driver runs the actual scene and uses Godot Image operations to composite visible sprites. It approximates draw order, excludes shaders, clipped reflections, HUD and polygon overlays and cannot prove live sorting or animation. Gold numbers give vertical pixels from each near working edge to its own floor. The measurement table evaluates declared landmarks. It does not detect edges automatically.

The playable cast retains the common 1.25 map scale and current animations. The height sheet informs furniture and staging. Character-specific redraws are still separate. Sergio's twin takes 56 × 50 px including rails, a 52 px mattress and a 25 px edge. Contact checks cover three points on the new bed and a walkable point at the old foot. Alex keeps a wider bed to seat three people during the story. The school snapshot and ticket recur in the later apartment. That apartment uses the existing neighbor A art for the personal story NPC, without changing dialogue or identity.

Full Court Press uses the same fixtures and collision apron. The clerk already had some clearance in #82. Moving her back another 9 px and extending the talk area 9 px keeps the customer end fixed. Check the mirror and number 33 jersey from the aisle. The barber has the same facing coverage as before. Jimmy's cooler and cabinet are wall scenery. The west deli gets bread racks while Juniper has the handwritten specials and prep line. Corpodega keeps its cold repeated fixtures. Rooms that already had fully painted backdrops received localized lighting, small details or contact shadows.

## Vehicles and UI

![Head-in driveway, placement study](gallery/drive.png)
![Everybody Eats, placement study](gallery/convoy.png)

These are static composites from the earlier Whitestone proofs. The sedan faces the backyard. Check the 92 × 113 collision footprint, raised marker, cat and old man's approach. The combat study uses sample numbers and approximates label typography. Two black sedans retain the 140 × 70 summon slots. The result line totals damage and party healing, counts boosts and knockouts, and leaves individual amounts over targets. The detailed action description remains available. Gantry places Viktor on the left and Sergio on the right, with Alex's brief cut on Sergio's side. Preserve the existing frame data order. The map has a new header and separated legend, with controls and geometry untouched.

## Rebuild and verify

Use Node 24 and sharp 0.35.6 available externally. The source atlases are generated concept artwork. The recipe crops, samples, quantizes and hardens them at destination size, adds pixel geometry, lettering and lighting and reads the earlier source paintings. These are a mix of sampled and hand-placed pixels. No runtime smoothing or new project dependency is required.

```sh
node docs/pt08/art/paint.cjs
godot --headless --path . --import
godot --headless --path . --fixed-fps 60 -s res://tests/run_tests.gd
godot --headless --path . --fixed-fps 60 -s res://docs/pt08/art/run.gd -- /tmp/proof08/after
node docs/pt08/art/gallery.cjs /tmp/proof08
node docs/pt08/art/vehicles.cjs
```

For the gallery, run the same proof scripts against 4bcd8d1 in another worktree first, writing /tmp/proof08/before. Copy only the two proof scripts into its docs/pt08/art directory. The build scripts reproduce the scene placements. Resource identifiers were kept stable in the checked-in scenes to minimize unrelated churn.

## Claude and Antigravity

Claude, review counter reach, story prop anchors and the car footprint before integration. Antigravity, please independently run the display-backed scale capture, inspect the three annotated rooms, check the Pinche Gato approach and verify both normal and skipped Everybody Eats playback. Check the longest Gantry warnings against popups, the phase III portrait swap and the discovered-place map legend on controller. Compare the map, combat and rooms at native scale. Report visual failures separately from existing shutdown diagnostics. James retains final approval.
