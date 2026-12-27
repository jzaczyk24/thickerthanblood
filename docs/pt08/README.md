# Whitestone | Scale review

James selected **Full Court Press** and endorsed the cast heights. James approved this calibration. See the [production review](REVIEW.md). These are 640 × 360 diagrams using the current south-facing field art, with nearest-neighbor resizing of the visible sprite for comparison only. No runtime edits or production resizes. Run `node docs/pt08/scale.cjs` from the repository root with Node 24 and sharp 0.35.6 available externally.

![Height lineup](lineup.png)

Use 14 px per vertical foot, rounded to the nearest pixel with ties up. Shoe line to visible top is a proxy. Keep ground anchors fixed across poses, allow hair and hats to sit above the anatomical crown and avoid scaling an entire animation from individual frames. The teenage and adult sheets differ in detail, face and build. Match their rendering before judging age from height alone. Tina, Darius, Giulia and Viktor have measurement targets only here.

![Plain room](room.png)
![Measured room](dimensions.png)

Gold is vertical height in pixels from each object's floor line. Blue is floor depth. Trial projection uses 16 px per foot across and 8 px per foot into the room. A 39 × 75 inch twin occupies 52 × 50 px on the floor plus 26 px to the mattress. Check a reclining pose before locking depth. The mattress is 1 px above the existing 19 to 25 px range. Try 21 inches (25 px) in the pilot to retain the existing standard. Do not relax tests. Keep the current [scale standard](../production/scale.md) and ADR 0028 active until reviewed.

![Full Court Press counter comparison](clerk.png)

The clerk's 5 ft 6 in is a test assumption. In this diagram the near edge is 47 px high with 16 px depth. The working aisle reveals 49 px instead of 30. Playtest 07 already has a 46 px counter. Test the actual art and available floor before choosing a new foot position. Check that the counter occludes the lower body, the till clears the face, and the interaction remains reachable.

## Review order

1. James reviews these ratios. ChatGPT then paints Sergio's bedroom with directional daylight, worn paths, contact shadows and personal detail. Preserve the approved palette, portraits and hard pixel edges.
2. Contrast Juniper Valley's crowded hand-lettered sandwich wall, tubs and steel prep area with Corpodega's cold chain-store lighting, straight aisles and repetitive shelving. Review both before expanding to all interiors.
3. Carry the scale through the older Italian barber and stations, Full Court Press with original team marks, Jimmy's bottled drinks and arcade cabinet, the Morales apartment, Lou's landing and remaining rooms. Coordinate occlusion, collision, lights and walkable space with Claude. Keep editable sources and native before/after proofs.
4. Separate reviews cover the head-in driveway sedan, black luxury sedan in Everybody Eats, combat text hierarchy, Gantry portraits (Viktor left, Sergio right) and map styling. Retain party, level-up and victory screens and approved music.
