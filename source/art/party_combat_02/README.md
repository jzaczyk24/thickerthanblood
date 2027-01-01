# Party combat 02 | Review

![Signature poses](signatures.png)

The four production resources retain their paths and pose names. Each sheet has four rows of four drawings. The first row goes from idle to guard, the second covers windup, contact and two reactions, the third contains both specialties, and the last covers fatigue and collapse. A one-pixel dark silhouette and a common foot baseline are applied at native size. Small hand and fabric details vary between drawings.

## Claude handoff

Take this on the latest Queens combat branch. Keep the field sheets intact. Wire the Darius alternate only in mirrored_field as described in assets/combat/party/README.md. Verify the ordinary west and boss east formations, including the number 24, turn cursor, hit numbers and Gantry guard breathing. Test quick and normal speed, interrupted actions, repeated guards, KO and revive. Retain existing timing and gameplay. Inspect Tina's intervention and Sergio's intercept when triggered outside their turns. Keep the existing call reel and Frequent Flyer artwork. Report any downstream tools that still assume the old 48-pixel column width.

## Rebuild and review

Use Godot 4.8. From this folder run godot --headless --path . -s build.gd with the repository layout intact. This regenerates the party PNG and SpriteFrames files. Import from the game root and run godot --headless --path . -s res://source/art/party_combat_02/verify.gd. The script can also run as verify.gd at the root of an isolated project containing assets/combat/party. Check for five PASS lines.

Optional reel generation in an isolated project requires a frames directory and the Whitestone 150th and after-hours backdrops copied to bg.png and night.png respectively. Append -- --reel to the verification command. The 520 PNGs at 20 fps show a lineup followed by enlarged crops of the two formations. This samples actual resource timings without the combat controller, HUD, hit stops or sound.
