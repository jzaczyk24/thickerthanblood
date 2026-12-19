# Queens on foot | Neighborhood asset guide for Claude

[Street kit 01 and Godot placement notes](QUEENS_KIT.md)

**Autumn 2002 · Seven playable areas · 1990 prologue separately staged**
Based on `art/queens-battlefields` at `168f579`. Check this branch's assets are present before wiring encounters. Start with Freddy's, then block out one recognizable walk per neighborhood. Preserve the order of turns, crossings, barriers and destinations when shortening the walk.

## How to use this handoff

- **Map** links open local, north-up excerpts from the U.S. Census Bureau's [Census 2000 Queens block map index](https://www2.census.gov/geo/maps/blk2000/st36_NewYork/CountySubdivision/3660323_Queens/CBS3660323_000.pdf). Open the numbered PDF for surrounding streets. Red numbers identify census geography. Ignore them for addresses. The sheets establish streets and water near 2002. They cannot establish 1990 tenancy, architecture, business names, exact doors, bus stops or camera angles.
- **Locked** means project continuity. See the [story bible](../STORY_BIBLE.md), [neighborhood scenes](../QUEENS_DEEP_CUTS.md) and [existing 150th Street layout](150th_street.md). **Stage** means a proposed in-game location within that geography. Every shop, yard and encounter placement below is staging unless marked locked. Never geocode a painted sign.
- **Concept** opens a full illustration from the Queens concept pack. Keep these and the map crops in `docs/levels/queens/`, under the existing Godot ignore rule. Borrow materials, silhouettes, lighting and density. Characters are baked into the illustrations. Build walkable ground, occluders, doors and collision separately.
- Every battle filename below is relative to `res://assets/combat/backgrounds/`. These are fixed combat views. Their left and right edges do not define exploration exits. A backdrop assignment describes where a fight would look right. It does not authorize adding a fight.

## 01 · Malba | The house is the entire level

[Concept](queens/01-Malba.png) · [Map](queens/malba.png) · [Sheet 005](https://www2.census.gov/geo/maps/blk2000/st36_NewYork/CountySubdivision/3660323_Queens/CBS3660323_005.pdf)

**Locked** · One fictional waterfront property. Use Malba Drive near North Drive and 7th Avenue for the approach. Keep the expressway inland. Walk through the gate to the circular drive, enter the house, then reach the terrace on the water side. The terrace should reveal a view the street cannot see. No real mansion address or playable tour of Malba.

| Battle art | Stage and sightline |
|---|---|
| [`malba_gate.png`](../../assets/combat/backgrounds/malba_gate.png) | Blue hour, ironwork between lit brick piers. Outside looking in. Put the arrival trigger before the gate. |
| [`malba_driveway.png`](../../assets/combat/backgrounds/malba_driveway.png) | Inside the gate, car and stone forecourt facing the front door. The Cadillac joke plays through the fence. Keep Ettore's glove compartment accessible. |
| [`malba_terrace.png`](../../assets/combat/backgrounds/malba_terrace.png) | Rear balustrade at sunset. Water and bridge beyond the lawn. Treat the bridge as a composed view, with no implied crossing. |

Keep the kitchen phone, upstairs rooms and stereo in consistent places across both years. The basement kitchen and formal rooms are separate destinations if built. Keep this a safe home unless the script explicitly breaks that rule.

## 02 · Whitestone | Learn the block by its doors

[Concept](queens/02-Whitestone.png) · [Map](queens/whitestone.png) · [Sheet 005](https://www2.census.gov/geo/maps/blk2000/st36_NewYork/CountySubdivision/3660323_Queens/CBS3660323_005.pdf) · [Built level](../images/150th_street_map.png)

**Locked** · 149th Street to Clintonville Street, 12th Avenue to Cross Island Parkway. Target 60 to 90 seconds. On 150th going south, pass **12th Avenue, 12th Road, 14th Avenue, then the parkway**. The built slice begins at 12th Road. Extend north for 12th Avenue. Preserve the current grid rotation, 32 px tiles, 2 m per tile and solid mainline. The newer OSM trace supplies game geometry. Use sheet 005 to check street order.

| Locked destination | Door and approach in the current level |
|---|---|
| Clothing and gear, 12-42 150th | East-facing wall at tile (26, 16). Approach from the 150th sidewalk and walk west. |
| Freddy's, 12-66 150th | East-facing wall at (26, 55). Preserve the mapped 12-68 footprint and return spawn `pizzeria_front`. The project uses 12-66. |
| Bodega, 149-48 14th Avenue | Turn west toward the lot. Walk south into the north wall at (12, 80). Keep the entrance off the parking lot. |

| Battle art | Stage and sightline |
|---|---|
| [`whitestone_150th.png`](../../assets/combat/backgrounds/whitestone_150th.png) | Golden storefront light, striped awning and sedan. Use for `data/encounters/pizzeria_street.tres`. Keep Freddy's door intact even if the painted shops differ. |
| [`whitestone_side_street.png`](../../assets/combat/backgrounds/whitestone_side_street.png) | Detached houses and clear curb. Stage the hockey reversal on 12th Road toward 149th. Match the curb and framing across years. Put the lawn chairs by a garage. |
| [`whitestone_after_hours.png`](../../assets/combat/backgrounds/whitestone_after_hours.png) | Shutter, barber pole and wet asphalt. A late return to the commercial strip near 14th. Keep the same doors and street lamps. |

**Exploration kit** · Under `assets/environment/whitestone/`, use `street.tres` with `street.png` for ground. Keep `shops/freddys_east.png` on the existing corner. Reserve `freddys_corner` for review and `freddys` for a straight façade. Use `bakery` on a free front, never over a working door. The bakery beside Freddy's in the concept is a composition suggestion.

- In `modules/`, put `sash` and `sash_ac` upstairs. Use `door`, `display` and `striped_awning` at shop level. Keep `red_awning` and `booth` with Freddy's and `bread` in the bakery window.
- In `props/`, anchor `lamp_150` and `hydrant` at the curb. Space `mailbox`, `news_box` and `payphone` around the commercial corners. Set `flag` and `mums` by entrances, `maple` in a tree pit and `sedan` in a parking space. Leave a continuous walking lane. Keep the Q14 conversation on 150th and Whitestone Lanes off-map.

### Before Eleven | 1990 only

[Street atlas instructions](../../assets/environment/prologue/before_eleven/README.md) · [Room rectangles](../../assets/environment/prologue/README.md) · [Scene sequence](../PROLOGUE.md)

Use the existing 1600 × 480 side view. At sidewalk y 224 the door centers run left to right from Morales (168) to Lou (480), bakery (832), then Dee's aunt, the Seller (1312). These are scene pixels. Do not transfer them into the 2002 tile grid.

- In `assets/environment/prologue/`, use `derived/street_1990.png` for the assembled street. The sources are `before_eleven/street/block.png` and `facades.png`, registered by `before_eleven/atlas.json`. Avoid drawing both versions. Review sheets stay outside gameplay.
- Read each room sheet top then bottom. `kitchens.png` holds Morales then DiStefano. `bedrooms.png` holds Alex then Sergio. `whitestone.png` holds the bakery then Lou's landing. Preserve the existing scene transitions to Malba.
- Keep the cart by Lou for the refrigerator and at Seller for the stereo. Use `props/cart_turns.png` under `before_eleven/`, anchored at the wheels. Keep the board and clock as separate interactables. Check painted-in items before placing any `derived/props/` cutout. Let the stereo travel with the story.

## 03 · Flushing | Make the way back different

[Concept](queens/03-Flushing.png) · [Map](queens/flushing.png) · [Sheet 012](https://www2.census.gov/geo/maps/blk2000/st36_NewYork/CountySubdivision/3660323_Queens/CBS3660323_012.pdf)

**Locked** · College Point Boulevard to Union Street, Northern Boulevard to the Main and Kissena junction. Target 2 to 3 minutes. Start by the closed RKO at Northern and Main. Walk south past 38th and 39th, cross Roosevelt, then pass the rail crossing toward Kissena. Return by Prince Street via a rear entrance and 39th. Keep the upstairs doors readable among the signs.

| Battle art | Stage and sightline |
|---|---|
| [`flushing_main.png`](../../assets/combat/backgrounds/flushing_main.png) | Red and gold restaurant fronts at dusk. Main between 39th and Roosevelt. Put the lunch memory and stair to an upstairs business on this walk. |
| [`flushing_roosevelt.png`](../../assets/combat/backgrounds/flushing_roosevelt.png) | Sporting goods, electronics, bus shelter and taxis. Intended for Roosevelt off Main, toward Prince. **Hold for correction** at the subway corner. Use `flushing_main.png` there meanwhile. |
| [`flushing_loading_court.png`](../../assets/combat/backgrounds/flushing_loading_court.png) | Twin shutters, steam and pink reflections. Fictional delivery court behind Prince and Main between 39th and Roosevelt. Give it a second exit onto 39th. |

**Rail correction** · The [historic Main Street station record](https://s3.amazonaws.com/NARAprodstorage/lz/electronic-records/rg-079/NPS_NY/04001147.pdf) places the 7 underground at Roosevelt. Remove the high steel at the right of the Roosevelt plate before using it at Main. Keep stairs, buses and taxis. The rail crossing south of Roosevelt is a separate landmark. Do not extend Jackson Heights' elevated track through downtown Flushing.

## 04 · Jackson Heights | Let the sound tell the player where they are

[Concept](queens/04-Jackson-Heights.png) · [Map](queens/jackson.png) · [Sheet 010](https://www2.census.gov/geo/maps/blk2000/st36_NewYork/CountySubdivision/3660323_Queens/CBS3660323_010.pdf)

**Locked** · 74th to 82nd, Roosevelt to 37th Avenue. Start at Broadway, 74th and Roosevelt. Go north on 74th across **37th Road** to **37th Avenue**, east to 82nd and south to the train. Keep Broadway diagonal at the transfer. Leave the Eagle on 73rd offscreen. Walk time remains open.

| Battle art | Stage and sightline |
|---|---|
| [`jackson_heights_roosevelt.png`](../../assets/combat/backgrounds/jackson_heights_roosevelt.png) | Green columns, train and striped shadows. Run east along Roosevelt toward 82nd. Cut conversation with passing trains here. |
| [`jackson_heights_74th.png`](../../assets/combat/backgrounds/jackson_heights_74th.png) | Jewelry and sari windows on 74th between 37th Road and 37th Avenue. Put the calling cards near the turn. Stage the tenant's rear delivery stairs behind the row. |
| [`jackson_heights_gardens.png`](../../assets/combat/backgrounds/jackson_heights_gardens.png) | Quiet fenced court. Look north from the 37th Avenue edge near 79th. Use the garden as scenery beyond the limit. Keep the player on the public side. |

## 05 · Astoria | 31st Street and 31st Avenue do different jobs

[Concept](queens/05-Astoria.png) · [Map](queens/astoria.png) · [Sheet 009](https://www2.census.gov/geo/maps/blk2000/st36_NewYork/CountySubdivision/3660323_Queens/CBS3660323_009.pdf)

**Locked** · 29th Street to Steinway, 30th Avenue to Broadway. Target 2 minutes. Start with coffee on 30th Avenue. Turn south under the tracks on 31st Street. At 31st Avenue head east to friends, then reach Steinway for gear and records. Return along Broadway for food, pool and the diner.

| Battle art | Stage and sightline |
|---|---|
| [`astoria_cafe.png`](../../assets/combat/backgrounds/astoria_cafe.png) | Blue awnings and outdoor tables on 30th Avenue just east of 31st Street. Keep the four regulars at the same table on return visits. |
| [`astoria_under_the_el.png`](../../assets/combat/backgrounds/astoria_under_the_el.png) | Steel bays and reflected diner light on 31st Street toward Broadway. Put traffic noise, heavier wear and encounter pressure here. |
| [`astoria_stoops.png`](../../assets/combat/backgrounds/astoria_stoops.png) | Sunlit brick and trees on 31st Avenue around 33rd Street. Place the satellite dispute above neighboring stoops. Fade the train as the brothers walk east. |

## 06 · Jamaica | Save the space for 165th

[Concept](queens/06-Jamaica.png) · [Western approach](queens/jamaica_w.png) · [Shopping core](queens/jamaica_e.png) · [Sheet 027](https://www2.census.gov/geo/maps/blk2000/st36_NewYork/CountySubdivision/3660323_Queens/CBS3660323_027.pdf) · [Sheet 028](https://www2.census.gov/geo/maps/blk2000/st36_NewYork/CountySubdivision/3660323_Queens/CBS3660323_028.pdf)

**Locked** · Van Wyck to Merrick, Hillside to Archer. Target 2 to 3 minutes. Compress the western approach. Orient at Parsons and Archer, walk up to Jamaica Avenue, head east to 165th and turn north toward 89th. Keep the curb busy on Jamaica Avenue and the pedestrian shopping corridor clear of through traffic.

| Battle art | Stage and sightline |
|---|---|
| [`jamaica_market.png`](../../assets/combat/backgrounds/jamaica_market.png) | The 165th arch and sneaker shops. Enter from Jamaica Avenue. Put the vendor table on the walk to the [Colosseum at 89-02 165th](https://www.ripcony.com/wp-content/uploads/2025/05/Jamaica-Colosseum-Ripco-OM.pdf). Give the mall its own indoor loop. |
| [`jamaica_records.png`](../../assets/combat/backgrounds/jamaica_records.png) | Night record bins, jewelry and neon on Jamaica Avenue west of 165th. Use the fictional dancehall counter here. Keep the dark steel at far left local to the shop or mask it. No continuous elevated line over this stretch. |
| [`jamaica_truck.png`](../../assets/combat/backgrounds/jamaica_truck.png) | Box truck, bus and service doors. Stage just west of Merrick by the 165th Street bus terminal, off the pedestrian strip. Keep the loot vehicle distinct from Dee's moving truck. |

## 07 · Long Island City | Two approaches to the same water

[Concept](queens/07-Long-Island-City.png) · [Basin](queens/basin.png) · [Waterfront](queens/lic.png) · [Sheet 008](https://www2.census.gov/geo/maps/blk2000/st36_NewYork/CountySubdivision/3660323_Queens/CBS3660323_008.pdf) · [Sheet 016](https://www2.census.gov/geo/maps/blk2000/st36_NewYork/CountySubdivision/3660323_Queens/CBS3660323_016.pdf)

**Locked** · East River to 11th Street, [Anable Basin, also called 11th Street Basin](https://uscode.house.gov/us/usc/119-136/t33/s59c-3/), to the Midtown Tunnel approach. Target 2 minutes. Keep the river west and the basin north. From 11th take 49th toward Vernon, turn up to 48th, then head west past 5th toward the water. Use the Borden edge for freight traffic. Keep the tunnel closed to pedestrians.

| Battle art | Stage and sightline |
|---|---|
| [`lic_docks.png`](../../assets/combat/backgrounds/lic_docks.png) | Exterior brick loading apron and chain-link near 5th and Borden. The docks here serve trucks. Put the lunch truck and chalk orders outside the fence. |
| [`lic_warehouse.png`](../../assets/combat/backgrounds/lic_warehouse.png) | Interior trusses, crates and amber loading bays. Enter from the same yard. Return to the apron after combat. Keep this space enclosed. |
| [`lic_gantry.png`](../../assets/combat/backgrounds/lic_gantry.png) | Ordinary twilight visit near the river end of 48th. Gantries to one side, Midtown across the water. Establish the railing and skyline on the first visit. |
| [`lic_gantry_final.png`](../../assets/combat/backgrounds/lic_gantry_final.png) | **Volkov only.** Same waterfront at night. Move under the structure with steel overhead, river behind the party and Manhattan beyond. Hold through all three bars. |

Keep Gantry inside LIC. The industrial path in the concept compresses the walk to the park. Preserve the change from fenced yard to public waterfront. Keep both the Twin Towers and One World Trade out of 2002 views. Reserve `assets/title/gantry.png` for the title screen.

## Godot integration and acceptance checks

1. Set the existing [EncounterData](../../src/combat/encounter_data.gd) `backdrop` Texture2D on each authored encounter. [CombatScene](../../src/combat/combat_scene.gd) defaults to Whitestone when that field is empty. The pizzeria encounter currently relies on that default. Assign its plate explicitly when touching it. No global district switch is needed.
2. Preserve the six **Made in Queens** cuts in order. Use Whitestone shops, Flushing Main, Jamaica market, Jackson Heights Roosevelt, Astoria café and LIC twilight. Never insert the estate or the night finale. Restore the active encounter's plate after the sequence.
3. Walk both directions through each route. Test shop returns, one clear sidewalk lane, stairs, solid water edges and inaccessible expressways. Time the direct route without dialogue. Shorten repeated fronts before losing an intersection.
4. Review the 640 × 260 battle view inside 640 × 360 at 1× and 2× with nearest filtering. Check feet, HUD, lamps, signs and skyline. Test a non-Whitestone battle and all three Volkov transitions. Keep the night stage through the score changes.
5. Outside Whitestone and the prologue, budget separate exploration tiles, storefronts, interior art, collision and entrances. The seven illustrations and 22 battle plates establish the look. They do not supply those playable layers.
