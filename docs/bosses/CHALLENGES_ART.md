# Challenge opponents: all fourteen

James's sheets are in `source/art/challenge_01/` (PR 124) and `challenge_02/`
(PR 126), never modified: a left-facing battle pose on the left, a dialogue portrait
on the right.
`python3 tools/extract_boss_art.py` splits them by silhouette into
`assets/bosses/challenge/` (full-size crops in `assets/bosses/full/`).

| Enemy id | Bout | Proposed name (not used in game) | Battle height |
|---|---|---|---|
| retired_boxer | astoria_exhibition | Astoria coach | 58 |
| sparring_partner | astoria_mastery | | 60 |
| wrestler_1 | wrestling_bout_1 | The Towfather (undecided) | 66 |
| wrestler_2 | wrestling_bout_2 | The Conductor | 70 |
| wrestler_3 | wrestling_bout_3 | The Meter Maid | 68 |
| wrestling_champion | wrestling_championship | Tank Malone | 70 |
| mastery_whitestone | whitestone_mastery | Garage Brawler | 59 |
| mastery_flushing_1 | flushing_mastery (first of four) | Frosted Tips | 60 |
| mastery_flushing_2 | flushing_mastery (second) | Velvet Rope | 64 |
| mastery_flushing_3 | flushing_mastery (third) | Two-Way | 62 |
| mastery_flushing_4 | flushing_mastery (fourth) | Last Call | 62 |
| mastery_jackson_heights | jackson_heights_mastery | Kitchen Brawler | 62 |
| mastery_jamaica | jamaica_mastery | | 60 |
| mastery_lic | lic_mastery | | 64 |

Heights are set per figure (each sheet fills its own frame); the party is about 60.

## Wiring

- By enemy id in `BossArt` (`src/combat/boss/boss_art.gd`), not in
  `data/enemies/challenges/`, which `tools/build_challenges_data.gd` rewrites.
  IDs, names, stats, rules, rewards, AI, saves and overworld sprites are as before.
- As with the chapter bosses, the renders face left and are never mirrored: the
  opponent stands on the right, the party on the left (mirrored). The four Flushing
  opponents stand two by two.
- Where names are too long to fit, enemy labels use initials; numbered names keep the
  number (`Row 1` to `Row 4`).
- Turn order: a face cropped from the battle pose.
- Portraits: only the retired boxer speaks (`BOXER`), so only his is used in
  dialogue (`assets/portraits/npc/boxer_neutral.png`). The other thirteen appear in
  the gallery. None is given to the promoter or bouncer.
- Boss Gallery, Challenge bouts: one row per opponent, showing its pose and portrait.
  The four Flushing rows all start the four-on-one. Previews hold the bout's weapon rule
  (bare hands; improvised).

## Combat poses

Each enemy has idle_e, idle_s and idle_w sharing one left-facing stance.
Call DirectionalSprite.set_pose with guard, strike, hit, windup, winded or down.
Use clear_pose to return to the stance. Each state holds a single keyframe.
Seven extended-arm mastery renders now supply the strike, with a new ready stance.
The other seven retain their original idles. Feet end one pixel above the bottom
of each cell. All action cells are 128 pixels wide and keep the original height.

The final cell on each sheet is an optional signature. These keys are for art
selection only. They add no ability, damage or timing rules. Claude can bind them
to existing actions where appropriate and keep strike as the fallback.

| Enemy | Signature key |
|---|---|
| mastery_flushing_1 | side_kick |
| mastery_flushing_2 | body_hook |
| mastery_flushing_3 | roundhouse |
| mastery_flushing_4 | knee |
| mastery_jackson_heights | hammer |
| mastery_jamaica | uppercut |
| mastery_lic | shove |
| mastery_whitestone | overhand |
| retired_boxer | hook |
| sparring_partner | cross |
| wrestler_1 | tackle |
| wrestler_2 | clothesline |
| wrestler_3 | elbow |
| wrestling_champion | bear_hug |

## Rebuilding and review

After extracting base art, run `godot --headless -s build.gd` from
`source/art/challenge_poses`. The builder reads the transparent masters and
the original idle PNGs. From the project root run `godot --headless --import`
then `godot --headless -s tests/run_tests.gd -- challenge`.
For the lineup reel, pass an existing absolute output directory to
`godot --headless -s source/art/challenge_poses/review.gd -- /tmp/chalreel`.
Play the numbered PNGs at 2 fps. For actual combat staging see
`tools/capture_challenge_art.gd`.
