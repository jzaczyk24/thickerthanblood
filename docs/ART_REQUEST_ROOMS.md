# Art request: rooms (2026-12-25)

For ChatGPT. Attach the reference captures (game screens at 640x360) with this file.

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

## Where to put them

`assets/environment/whitestone/interiors/apartment/` for A, and
`assets/environment/whitestone/interiors/surrounds/` for B. Hand the files to Claude to place.
