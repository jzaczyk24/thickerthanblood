# Chapter bosses | Combat poses

![Strike comparison](strike.png)

Use the four existing BossArt chapter IDs. Each has guard, strike, hit, windup, winded and down plus one optional specialty. All face left. The boss stands on the right. Keep battle height 64 and the current sprite anchor. Idle remains 48×64 for the turn portrait. Action regions are 128×64 with transparent room for reaching arms and weapons. The visible soles end at row 62.

| ID | Signature | Proposed use |
| --- | --- | --- |
| foreman | pose_hard_hat | Adjusts his hat before a heavy swing |
| boxer | pose_uppercut | Rising counterpunch |
| burgundy | pose_cuff | Resets his cuff after a clean dodge |
| umbrella | pose_lean | Leans on the closed umbrella before committing |

The gallery still borrows a combat kit. The new specialties are available for scripting. No story encounters, stats, AI, move effects or timing changes. Check long reaches against the party and HUD before assigning the moves.

## Rebuild

Run Godot 4.8 from this directory with godot --headless --path . -s build.gd. The four local PNGs are preserved idle cells. The masters directory holds the action sources. From the game root import with godot --headless --import and run godot --headless -s tests/run_tests.gd -- chapter_poses. Also run boss_art and boss_gallery. The legacy extractor now leaves chapter combat sheets alone.

To recreate the comparison frames, run godot --headless -s source/art/chapter_poses/review.gd -- /absolute/existing/output/directory from the game root. The reel samples held poses at half-second intervals on the same backdrop for comparison. It does not represent combat timing or story locations.
