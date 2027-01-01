# GP01 | Across the River

Claude, integrate Gantry Plaza into the production game and deliver a signed macOS development build. Read AGENTS.md, docs/GANTRY.md and the latest docs/STORY_BIBLE.md first. Flag canon conflicts for James.

## Source and traversal

Copy individual PNGs from [plates](plates/) into production asset folders. Leave .gdignore here. Use nearest filtering and existing production sprites. Extract [Gantry-Plaza.zip](Gantry-Plaza.zip) outside the game and open Gantry/project.godot in Godot 4.8. See Gantry/README.md for controls and plaza.gd FLOOR and LINKS for reference geometry. The demo is a manual storyboard with illustrative crowd placement.

Connect LIC and transit to the 49th Avenue approach. Implement day, sunset and midnight for each 640×360 map. Walk from approach through entrance and promenade to pier, then check overlook, tracks shortcut, plaza and transfer bridge arena. Preserve production movement, scale, followers, collision, depth sorting and occlusion around railings, benches, gantries and supports. Keep feet out of the river.

Use LIC pedestrian routes and crowd logic. Show joggers, workers, lunch crowds, artists and visitors by day, fewer couples and photographers at sunset, sparse visitors at midnight and no civilians during the confrontation. Ordinary midnight exploration must never trigger the finale.

## Story and encounter

Preserve the last free night with all four characters individually playable, existing sidequest rules and no Sergio/Tina meetup. Confirm the point of no return and retain a recoverable pre-finale save. Gate entry on story flags.

Assign the three 640×260 battle plates 01/02/03 to movements I/II/III. Preserve ATB timing, balance, phase transitions, firearms, morale, guaranteed phase III draw, HUD, score transitions, checkpoints and retries. Use corrected PR 111 orientation for confrontation portraits, Sergio left and Viktor right.

Use src/levels/gantry/gantry_finale.gd for across_the_river, settlement, aftermath and his_fathers_son. Stage characters independently. Credit the actual final hit, then give Sergio his scripted moment. Cut to Alex on the left before Sergio smiles. Preserve His Father's Son. Leave Viktor's fate open. Weather progression and final brothers composition remain proposals. No new dialogue or unilateral story decisions.

## Development and acceptance

Expose the three exploration states, pre-confrontation, individual movements, full fight, ending review and complete arrival-through-ending run in the dev title selector alongside all existing slices. Keep lighting overrides and shot navigation dev-only.

Use isolated QA saves. Run the production suite and Gantry, combat, traversal, save and narrative regressions. Check all 24 field plates, eight maps, 48 round trips and 13 storyboard shots. Verify follower crossings, crowd collisions, scene depth, story gates, portraits, movement backgrounds, save/load, retries and physical controller navigation. Retest existing Queens routes.

Open an implementation PR with updated docs, results and outstanding issues. Supply signed GP01 macOS dev build, all eight midnight captures, representative day and sunset views and all three battle movements. Leave merging to James.
