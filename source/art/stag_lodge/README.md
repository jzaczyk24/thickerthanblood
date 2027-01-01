# Stag Lodge | House Show

![Dusk](Lodge/art/outside.png)
![Full room layout](house.png)
![Title bout scale proof](championship.png)

## Review

Open Lodge/project.godot in Godot 4.8 and press F5. Use arrows, WASD, D-pad or left stick. Enter, E or A enters the lodge. Take the middle aisle, turn left and talk to the promoter in burgundy. Left and right select a match, A previews it, Escape or B backs out. Walk out through the center of the south wall. Preview only, with no save writes, simulated fights or story gates. The four cards are unlocked for art review.

From Lodge run `godot --headless -s verify.gd` to check access, obstacles, all four cards and exit. Running `godot --headless -s proof.gd` produces native composites. The PNGs above are layout proofs, not production captures. Windowed verification via `godot -s verify.gd` also writes captures to the review folder.

## Claude | production handoff

Use only individual assets in Lodge/art. Keep .gdignore here. Do not copy the review scene over the game. Lodge/review references the existing Sergio field and combat sheets and QNS02 challenge art from PR 125. Keep using the game's actors, animations, controller bindings and combat system. No new street address is proposed.

* Update the builder for src/levels/queens/underground_venue.tscn and regenerate. Preserve underground_venue travel ID, entrance (256,352), south exit (256,378), 14th Ave car_west return, promoter (96,240), dialogue and progression. The rear EXIT sign is scenery. Outside is an optional arrival plate.
* Use staffed.png at (-64,-80), native 640×480. hall.png is the clean alternative if animating host. The camera shows 640×360, x=-64, top between -80 and 40. Keep player in x=10..502, y=126..378. Show sign on arrival, then pan to the party. Keep rear wall solid.
* Lodge/main.gd layers are bottom-center placements. BLOCKS lists rectangles in world pixels. Ring base moves from y=176 to y=204. Replace the old 12 px collision strip with a full barrier down to the apron. Tank moves from (384,128) to (424,148) so he clears the post. Keep him available as the incumbent only where the story permits. Check all party sizes and clear the aisle on return.
* Chairs use the original footprints. Use chairs2, chairs0, chairs3 and pair respectively. chairs1 is an unused alternate with a team-like monogram. Check tiny shirt marks on the regular battle backdrop before commercial use. Use the PA pair and preserve y-sort. Measure chair and counter landmarks per docs/production/scale.md.
* Promoter and Tank are 48×64 idle_s, feet row 60, scale 1.25. Use promoter_face for queens_promoter only. Tank's dialogue portrait comes from Challenge 01. Keep dialogue placeholders pending writing. No new bar service.
* battle.png for wrestling_bout_1 through 3, title.png for wrestling_championship including rematches. Both are 640×260. Use existing boss-right alignment. One original bell.wav hit at opening, effects bus. Preserve approved music. Optional belt, bell and chair art for card and reward presentation.
* Verify unlocks, friendly loss, $25/50/75/150 first wins, rematches, Fold the World awarded once, save/reload, followers, camera, controller and four combat captures. Keep fighter identities and resources unchanged. Return a separate integration PR and signed dev build.

Production still needs integration and physical controller review. No production scenes or game logic are changed here.
