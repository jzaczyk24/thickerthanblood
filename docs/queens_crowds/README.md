# Queens | Sidewalk casts

Each preview plays the exported sheets at 2× with shortened idle pauses. The four casts share the Flushing movement rig. Each has eleven sidewalk looks including a parent and child sharing one cell, plus one delivery worker reserved for hand truck routes.

## Street integration

Set `PedestrianDirector.neighborhood` in the inspector or before adding the director to the scene tree. Use one director per street. Keep setting routes, doors, waits, groups, deliveries, reserved areas and crossing geometry in the level builder. The selector only loads that street's cast. Leaving it unset preserves Flushing.

| Selector | Preview | Delivery |
|---|---|---|
| `astoria` | [Astoria](astoria.gif) | Bakery trays |
| `jackson_heights` | [Jackson Heights](jackson_heights.gif) | Produce crates |
| `jamaica` | [Jamaica](jamaica.gif) | Stereo speakers |
| `lic` | [Long Island City](lic.gif) | Strapped freight |

Every facing has four idle frames and eight walking frames. Six looks per neighborhood support wait and six support chat, with some overlap. Each 48×64 frame uses a (24, 64) foot anchor. The walk takes 500 ms at reference speed.

Edit the tagged Aseprite files under `source/art/queens/<selector>` using the [sprite pipeline](../production/aseprite.md). Preserve 12 columns and the extra role tags. Exports live under `assets/sprites/queens/<selector>`.

For scene QA, walk both directions past a stop, a pair chatting and a delivery loop with followers active. Check the local cast, crossing clearance, depth sorting and door access. These previews show animation only.
