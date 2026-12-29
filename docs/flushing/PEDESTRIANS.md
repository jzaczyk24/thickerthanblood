# Flushing | People on Roosevelt

![Crowd at walking scale](Roosevelt-Motion.gif)

These motion studies use the exported sprites. The street is a staged composite at map scale. The lineup plays at 2× size with shortened pauses for review. Neither is screen footage.

![Twelve sets in eight directions](Flushing-Pedestrians.gif)

## Cast and movement

| Row | Left to right |
|---|---|
| 1 | Accountant with briefcase, student with textbook, older shopper with plaid bag, shopper with two bags |
| 2 | Porter with hand truck, cook on break, vendor in apron, commuter with headphones and backpack |
| 3 | Parent and child, newspaper reader, basketball player, nurse in scrubs |

The family shares a cell so a turn or despawn cannot separate them. The porter stays on the delivery paths. Other walkers draw from a shuffled pool. Conversation spots use pairs. Bus queues leave shoulder room around the pole. The ambient actors still have no collision or interaction.

Each 48×64 cell is anchored at (24, 64). Each direction has four idle frames and eight walk frames, including both contacts, lifts and passing poses. This pass uses more frames than the older 1+4 convention. The eight steps of the animation take 500 ms at 64 px/s. Playback follows walking speed. Six looks have four-frame wait cycles and six have four-frame chat cycles for each direction. There are 1,536 cells across all sheets.

## Sources and checks

Editable RGB sources and specs live in `source/art/flushing`. Sheets, metadata, locks and SpriteFrames are in `assets/sprites/flushing`. The initial sources were encoded directly and decoded independently to check every cel and duration. Use the [existing Aseprite workflow](../production/aseprite.md) for revisions. Keep the extra tags and use 12 columns when exporting. The 5-column create command only supports the older layout.

Start Development Slices → Flushing. Approach the Q14 from outside the camera area to see the queue form. Walk west past Shanghai Johnny’s and Overtime Sports to see the hand truck, then cross Main to the arcade. Try Low, Normal and High. Check occlusion near the entrances and the mother and child at turns. Verify on a live display before merge.
