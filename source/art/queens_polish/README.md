# Queens polish 01 | Claude handoff

![Transit and cast at 2x](review.png)

Copy only the selected game PNGs into production. Leave .gdignore, masters and review here. Use nearest sampling. These are new visual assets for integration, not a runtime patch.

## Staff and gym

Each key in tools/data/queens_shops.json has a matching 48×64 PNG. Replace only the look field through the townsfolk pipeline. Register a single idle_s frame at (0,0) for these standalone images, not the y=128 offset of the older sheets. Feet end at row 60. Check every counter masks the lower torso correctly. Preserve stock, prices, interaction targets, save IDs and writing. The office sprite represents the counter attendant.

Use boxer_red on the left and boxer_blue on the right in the Astoria ring. These are static guard poses. Keep the outdoor boxer and existing sparring logic. Treat training_teacher as a casting proposal pending story review.

## Transit

Use the 96×80 textures with origin (-48,-80) in src/world/neighborhood/subway_stair.gd. Extend tools/queens_crowd_builder.gd to select by neighborhood without changing Flushing. Preserve the existing 80×56 reservation and queue target at (0,8). Check railings against walk paths and canopy depth against passing heads.

| Entrances | Texture |
| --- | --- |
| Astoria, 30th and Broadway | astoria_n |
| Roosevelt, 74th and 82nd | jackson_7 for elevated stair only |
| Archer, Parsons and Sutphin | jamaica_e |
| LIC, Vernon and 51st | Keep existing underground 7 |
| Future Queensboro Plaza | reserve_queensboro only |

Retain transfer information on travel prompts. Populate BusStop.routes from confirmed stop-specific data. Never infer routes from neighborhood-wide destinations. Keep unverified poles unlabeled and report them. Do not add travel edges.

## Upper walls

![Astoria](astoria_wall.png)
![Jackson Heights](jackson_heights_wall.png)
![Jamaica](jamaica_wall.png)
![LIC](lic_wall.png)

Use the 384×96 strips intact or the four 96×96 bays per neighborhood for three-tile accents. Preserve contiguous fire escapes and conduit. Vary placement deterministically by block. Keep storefronts, rooflines, doors, windows and signage unobstructed. Recheck Spice Lotus clipping and the column at Dhaka Sweets. Do not replace approved shop paintings.

## Acceptance

Regenerate all four streets and affected rooms from builders. Check all 13 counters, gym, seven stair positions, crosswalks, bus queues, followers, occlusion, travel and save/load. Test with controller. Return street and interior captures, test results and a separate integration PR. Moving traffic, location audio, additional tenants and station interiors are outstanding work.
