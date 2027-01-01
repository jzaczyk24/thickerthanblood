# 51. The Malba estate is thirteen painted screens whose year comes from the story

Date: 2026-12-31. Status: Proposed (James merges).

## Context

The walkthrough study in `source/art/malba/Malba` (PR 117) proved thirteen
places in 1990, 2002 and after Ettore's death. The game had one scripted
prologue kitchen and a graybox of the Malba grounds.

## Decision

- Data in `src/levels/malba/estate_plan.gd`: floors, the fourteen two-way links.
  `tools/build_malba_estate.gd` writes one `Level` scene per place, with the
  production player, follower, camera, doors and collision.
- `EstateRoom.story_era()` picks the year from flags that already exist
  (`pro_stage`, `pro_complete`) plus `story_ettore_dead`, which nothing sets yet.
  No new save fields; the save version stays 2.
- The prologue's kitchen scene is unchanged. The estate has its own kitchen
  scene on the same painting, so no scripted beat can fire while exploring.
- The drive list's Malba now arrives at the estate gate, and Alex's coupe in the
  driveway drives back. The graybox grounds scene stays in the project so a save
  made there still loads; nothing leads to it.
- The estate rooms belong to the `malba` neighborhood's DiStefano house
  (`interiors`), so visits and the map button work.
- Choosing the year by hand and door rings are in `src/dev/malba_dev.gd`, on the
  development build's pause page only.

## Consequences

The story sets `story_ettore_dead` when Ettore's death is written. Changing a
floor or a door means editing the plan and re-running the builder.
