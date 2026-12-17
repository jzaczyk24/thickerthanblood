# Before Eleven | 150th Street, Whitestone, 1990

Art handoff for the playable prologue in main at fa9e146. The review PNGs are staging mockups. The game still owns movement, dialogue, triggers, lighting, depth sorting and collision. No Godot code is included.

## Street

Use atlas.json. Each street entry pairs source and destination rectangles [left, top, width, height]. Draw trees, pavement and asphalt from street/block.png, then morales, lou, bakery and seller from street/facades.png. Source pixels are full resolution. Destination pixels are in the 1600 × 480 street. Render each layer once at its destination size and keep pixels aligned when scrolling. Preserve the existing zones and hide the blockout visuals, including the thin awning strip and stoop markers. The awning is already painted above the entrance.

| Landmark | Door center X | Sidewalk Y |
| --- | ---: | ---: |
| Morales | 168 | 224 |
| Lou | 480 | 224 |
| Bakery | 832 | 224 |
| Seller | 1312 | 224 |

The street review shows the whole route together for scale. Follow street_1990.gd for who and what appears in each story state. The bakery review uses the camera crop (512, 71, 640, 360). Keep the cart out of the bakery until Sergio leaves it. In the window, a smaller instance at (754, 208) should read behind glass. Use the separate clock at (1384, 150) only for the seller beat. Center the sedan over the existing trunk and car combined, starting at (734, 301). Leave trunk and passenger-door hotspots intact. Move the art with the car for Sunday.

## Actors

Each cast/*_sheet.png contains eight rows of five 48 × 64 frames. Left to right, idle then the four walk frames. Top to bottom, east, southeast, south, southwest, west, northwest, north, northeast. Bottom center anchor (24, 64). Follow the adult Sergio animation conventions. Use the teen sheets only in 1990. Ettore has separate 1990 and 2002 art.

Each *_actions.png is one row of eight additional poses in the same cell size. Columns from zero are push stride A, push stride B, carry in front, seated, reach high, hold wire, cradle laundry or plates, reach toward the back wall. The first two alternate. Other poses are holds. Mirror horizontal actions for west. Use the carried item as a separate layer. These are shared pose sets, not a bespoke animation for every interaction.

## Props

Each objects entry in atlas.json is [source left, top, width, height, suggested display width, height] in props/objects.png. Use the exact rectangles as the cutouts have uneven margins. For the moving cart prefer props/cart_turns.png. Each cell is 48 × 80 with wheel anchor (24, 80). Columns east, south, west, north. Rows empty, refrigerator, stereo. Keep the existing collision footprint. The oversized fridge is intentional. Park Lou beside it. The first three objects on the high-resolution sheet are alternate front views for close-ups.

Board and clock are standalone native-size sprites. The bedroom, kitchen and bakery backdrops have some props painted in. Avoid drawing duplicates over them. Bare-surface patches, lighting, loaded back-seat art, additional dialogue-specific animation and sound effects are outside this pack.

## Review

Check visually at 640 × 360 and 2×. Start with the bakery screenshot, then Lou's landing and the narrow walking lane in Sergio's room. Keep the taller character art anchored at the existing feet. Confirm the refrigerator does not cover a speaking face, the seller can reach the stereo, and the parked cart stays visible for Sunday's pickup.
