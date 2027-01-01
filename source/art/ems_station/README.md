# Tina's EMS station | Night Shift

Open Station/project.godot with Godot 4.8 and press F5. This standalone art review starts outside. Press E or Enter to go in. Walk with WASD, arrows or the left stick. Use E or the south face button to inspect. Escape cancels an inspection. R resets the session.

Stop by dispatch at upper left and the coffee counter at upper right. Approach the partner left of the rig and advance the silent portrait preview. Walk south between the yellow lines to the bottom center and interact to see the handoff. Come back to see the second expression. Leaving before talking skips the handoff. No save, inventory, audio or quest writes.

![Bay](Station/review_bay.png)
![Coffee](Station/art/coffee.png)
![Night Shift](Station/art/handoff.png)

## Claude integration

Use Station/art as the native source. Copy the selected assets into the game's normal import tree. Leave this nested review and Station/review references outside runtime. Keep the existing party and Tina sheets. The partner and dispatcher designs, dawn lighting, initials and exterior are proposals. Keep the location, agency and crew identities open.

In src/levels/queens/ems_station.tscn, put the 640×360 bay at (-128,-40) relative to the existing room. Subtract (128,40) from PLACES and BLOCKS in Station/main.gd. Props use bottom centers. Crew use 48×64 frames at 1.25 scale with feet near row 61. Sort by feet. Extend camera limits and walk bounds for both wings. Keep the entrance (192,288), Alex (192,248), partner (128,192), QuestMarker and south trigger (192,314) returning to Whitestone 14th Ave West at car_west. The rig is wider than the placeholder. Check followers around both front corners and the stretcher.

Keep data/dialogue/queens_ems_partner.txt and quest_tina_personal_story_done authoritative. Gate the exit insert on actual story completion and the existing unique Night Shift reward. The review's stage variable only simulates the timing. Never grant a second item. Check an unfinished visit, completion, reload and return. Keep the coffee and dispatch inserts optional. No new story lines or flashbacks.

## Reproduction

From the repository art folder run Godot 4.8 with --headless --path . -s extract.gd to rebuild the PNGs from masters. From Station run godot --headless --path . -s verify.gd to regenerate review_bay.png and exercise the route and return. Check for PASS. The small download includes only the review and this guide.
