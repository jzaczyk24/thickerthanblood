# The brothers’ cars | Queens, 2002

![Adler B32 on the left and Majima RZ-180 S on the right](../../../docs/images/vehicles_2002.png)

| Driver | Car | SpriteFrames | Drop-in map texture |
| --- | --- | --- | --- |
| Alex DiStefano | Adler B32 | [alex_coupe.tres](alex_coupe.tres) | [alex_coupe_map.png](alex_coupe_map.png) |
| Sergio Morales | Majima RZ-180 S | [takeda_rz180_s.tres](takeda_rz180_s.tres) | [takeda_rz180_s_map.png](takeda_rz180_s_map.png) |

The [story bible](../../../docs/STORY_BIBLE.md#the-brothers) gives the names used in the game. Keep the original asset IDs for compatibility with the Whitestone handoff.

## Choosing a view

Each resource contains seven single-frame views. Movement comes from the scene. Existing Sprite2D nodes can load the PNG directly.

| View | Pixels | Placement |
| --- | --- | --- |
| map | 72 × 126 | South-facing replacement for the shared sedan texture on selected nodes. Use the existing 1.6 scale and center anchor. Rotate by −90° for east. |
| n, s | 115 × 202 | Overhead at unit scale, already oriented |
| e, w | 202 × 115 | Overhead at unit scale, already oriented |
| side_e, side_w | 266 × 96 | Side profile at unit scale, align the tires to the road |

Use nearest filtering. Apply the vehicle multiplier only to the map view.

## Whitestone integration

For the 2002 trip, use the same car for departure, arrival, both parked DiStefanoCar nodes on 14th Avenue and the CarCallback drive. Update the scene builder as well as the generated scenes. Leave the generic sedan available for other drivers, including the car Pippo hides under. Keep Ettore’s 1990 sedan separate.

Check curb alignment, door reach, the hockey stick clearance and parking after Continue. Preserve the timing of Alex waiting for the kid.
