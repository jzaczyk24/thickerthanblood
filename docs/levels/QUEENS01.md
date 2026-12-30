# Queens Environment Integration 01

James's brief of 2026-12-30. Astoria (PR 104) was already in main; this branch brings in Jackson
Heights, Jamaica and Long Island City (PRs 105 to 107) and fixes what the graphical review and the
walked tests turned up.

## Exploring the development build

Title screen → Development Slices. Pick a neighborhood (Sergio and Alex), or **Custom party** to
choose who walks, who leads and where (Whitestone, Flushing, Astoria, Jackson Heights, Jamaica,
Long Island City). To move between neighborhoods without relaunching, use Pause → Development →
Travel, the station markers, or Return to slice selector. Malba is as it was.

## Fixed during integration

- The gym, the training restaurant, Darius's storefront and the warehouse drew their placeholder
  tile walls over the painted back wall. This hid the gym posters, the mural, the shelves, Darius's
  gloves and the warehouse racks.
- Those four rooms had no neighborhood map or location inside.
- Leading as Darius left his storefront with nobody to talk to, so *Paid in Full* could not move on.
  Checking his spot by the shelves now plays the same script.

## Counters

Thirteen counters sell existing items at existing prices (`tools/data/queens_shops.json`), the way
the Flushing food counters do. Clerks are existing townsfolk sprites, as stand-ins. Regenerate with
`tools/build_astoria.gd`, `build_jackson_heights.gd`, `build_jamaica.gd` and `build_lic.gd`.

## Still needed

### Writing and approval (James)

- Signature dishes from [Dining design](../DINING_DESIGN.md): menu, prices and effects.
- Shop names still marked as proposals: La Esquina Colombiana, Dhaka Sweets, Roosevelt Grocery,
  Jamaica Avenue Grocery. "Bakery Cafe" and "Iron Works" are working signs.
- Stock for the sari shop, sneaker shop, record shop, indoor mall and Iron Works. None has
  approved inventory, so none sells.
- Clerk lines at the new counters; the grocery cats' names and interaction.
- The storefront ownership conflict between the story bible and *Paid in Full* is unchanged.

### Art (ChatGPT)

- Clerks and owners for the thirteen counters, the training restaurant's teacher, and the Jamaica,
  LIC and Astoria teachers and tenants.
- The Astoria boxer and sparring partner are still block figures.
- Block interiors are flat tile, and facade strips repeat along whole blocks. This is the most
  visible gap when walking.
- Spice Lotus's sign is cut by the map's north edge. One elevated column stands in front of Dhaka
  Sweets' window.
- Side walls of the four story venues are still plain brick tiles.

### Audio

- Neighborhoods reuse their one street cue indoors. No new ambience for elevated trains, the
  waterfront or interiors.

### Systems

- Station maps: trains are still a menu at the street marker.
- No pedestrians or traffic outside Flushing and Whitestone.
