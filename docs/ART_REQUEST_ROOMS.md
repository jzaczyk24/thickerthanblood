# Art request: rooms (2026-12-25)

**Delivered and placed, 2026-12-26** (PR 74): the apartment and all six surrounds are in the game.

[Placement proof, notes and 640×360 reference captures](#art-handoff-for-claude)

## Look

Match the painted 1990 interiors (Morales kitchen, bedrooms, bakery): 16-bit pixel art, seen from
the front and slightly above, warm autumn light, same outline weight and palette family. Queens,
2002. Characters are 48 x 64. No real brand names or logos, no lettering unless a sign is listed.
No people in any image.

PNG, exact pixel sizes, hard pixel edges, no anti-aliasing, not drawn larger and scaled down.

## A. Morales apartment, 2002 (highest priority: the room is still programmer art)

Sergio's family apartment, the same home as the 1990 kitchen, twelve years later. Quiet and lived in.

**`back.png`, 512 x 384, opaque.** Floor and walls only, nothing that is listed as a prop.
- Back wall: the top 96 px, with windows.
- Side walls: 32 px wide at each edge. Front wall: the bottom 32 px.
- Door out: a gap in the front wall from x 224 to 288, with a mat in front of it.

**Props, each its own transparent PNG.** "Stands on" is where the bottom centre of the object
touches the floor, in room pixels. Keep the floor footprint; height above it is free.

| File | Object | Footprint (w x depth) | Stands on (x, y) |
|---|---|---|---|
| `prop_counter.png` | kitchen counter and cabinets, with sink | 192 x 24 | 384, 120 |
| `prop_table.png` | kitchen table with chairs | 96 x 40 | 352, 224 |
| `prop_partition.png` | hallway wall that divides hall from kitchen, seen end on | 16 x 128 | 208, 224 |
| `prop_tv.png` | small 2002 TV on a stand | 32 x 24 | 470, 184 |
| `prop_closet.png` | hall closet door | 32 x 16 | 64, 128 |
| `prop_crucifix.png` | crucifix with a dried palm tucked behind it, hung on the back wall | on the wall | 144, 104 |

Keep the floor around x 384 to 416, y 160 to 188 clear (a story moment happens there), and around
x 96, y 256 (someone stands there).

## B. Surrounds for the small shops

These rooms are smaller than the screen, so the sides show plain black. One backdrop per room,
**640 x 384, opaque**. The room is drawn on top, centred, so only the border shows. Paint a dim,
low-contrast surround that reads as the rest of the building (brick, party walls, stockroom
shadow). Nothing bright or detailed enough to look walkable. No signs.

| File | Room covers (x, y, w, h) in the backdrop |
|---|---|
| `surround_bodega.png` | 64, 0, 512, 384 |
| `surround_clothing_shop.png` | 64, 0, 512, 384 |
| `surround_deli.png` | 96, 32, 448, 320 |
| `surround_barber_shop.png` | 128, 32, 384, 320 |
| `surround_electronics_shop.png` | 128, 32, 384, 320 |

The apartment covers 64, 0, 512, 384; `surround_apartment.png` if you want one for it too.
Jimmy's Pizza fills the screen and needs none.

## Corpodega and Juniper interiors (in review, 2026-12-26)

Corpodega's door stays on the lot side, so its painted front can't be seen from the street.
Its interior carries the look instead. The [Corpodega interior](pt06/bodega/after.png) uses the existing bodega scene.
[Juniper Valley](pt06/juniper_valley/after.png) now has its own room and counter man.

### Shop handoff for Claude

Both rooms use the existing door, shop, trigger and collision positions. Keep the north-facing
Corpodega front as concept art. The western deli and Juniper share only the room geometry,
surround and coffee urn design. Regenerate Juniper with `tools/build_whitestone.gd`.
Use [room coordinates](pt06/rooms.json) for pivots and sorting. Both ledges measure 45 px.

| Room | Clerk feet | Near edge y | Customer feet | Check |
|---|---|---|---|---|
| [Corpodega](pt06/bodega/measured.png) | 112, 186 | 167 | 112, 243 | Walk around the shelf ends and check the tuna pickup. |
| [Juniper](pt06/juniper_valley/measured.png) | 128, 154 | 135 | 128, 211 | Check Alex at the counter and return through the south exit. |

The stills and walk clips are staged. Juniper uses `idle_s` in game. The [sandwich pose](pt06/juniper_valley/contact.png)
shows how to draw his hands over the counter for an optional serving animation. Blink, serve
and gesture frames are included. No new shop behavior or dialogue is required.

| | Corpodega | Juniper Valley Deli and Grill |
|---|---|---|
| Room size now | 512 x 384 | 448 x 320 |
| Exit | bottom centre | bottom centre |
| Needs | counter, clerk's side, coolers, shelves | counter, clerk's side, whatever the deli should show, plus the counter man |

Either room can change size or layout to suit the painting. What the game needs from the art:

- Native pixels, no scaling. An adult stands 79 px tall ([scale standard](production/scale.md)).
- Near edge of the service counter 43 to 51 px above the counter's own floor line.
- Empty floor and walls as one picture (`back.png`), and each thing a person can stand behind or
  in front of as its own transparent PNG.
- Clear floor in front of the counter for two people, and a clear way to the exit.
- Fictional brands only. Leave a sign, price or notice blank if its words aren't settled.

Put them in `assets/environment/pt06/bodega/` and `assets/environment/pt06/juniper_valley/`.

## Where to put them

`assets/environment/whitestone/interiors/apartment/` for A, and
`assets/environment/whitestone/interiors/surrounds/` for B. Hand the files to Claude to place.

## Art handoff for Claude

[2002 apartment at 640×360](rooms/apartment.png) is a placement proof. The camera crops 12 pixels at the top and bottom of the 640×384 surround. Keep the PNGs at 1× with nearest filtering. All coordinates in section A are local to the apartment.

| Sprite | PNG size | Local top left |
|---|---|---|
| Counter | 192×116 | 288, 4 |
| Table | 96×65 | 304, 159 |
| Partition | 16×201 | 200, 23 |
| TV | 32×50 | 454, 134 |
| Closet | 32×86 | 48, 42 |
| Crucifix | 32×71 | 128, 33 |

Place each prop by the bottom center of its **full canvas**. Keep transparent margins. The crucifix hangs above its interaction point. The TV has six clear columns at right so the visible cabinet ends at x 479. Snap the current x 470.4 visual to 470. The closet's existing 28×28 interaction area is separate from the 32×16 art footprint. Leave triggers and collision in place.

Use the surrounds behind the existing rooms at the offsets in B. The apartment uses the same offset as the bodega. The surround center is occluded. Keep the existing foreground and character sorting. Check the exit mat, TV, closet, crucifix, party occlusion at the partition, and both story positions after integration.

## 1990 reference captures

The middle frame of each existing Playtest 05 strip is reproduced here at native game resolution. These screenshots include the player for scale. All new art layers are unoccupied.

![Morales kitchen](rooms/reference-morales_house.png)
![Sergio’s room](rooms/reference-sergio_room.png)
![Alex’s room](rooms/reference-alex_room.png)
![Bakery](rooms/reference-bakery.png)
