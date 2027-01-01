# Challenge 01: eight opponents

James's sheets are in `source/art/challenge_01/` (never modified): a left-facing
battle pose on the left, a dialogue portrait on the right.
`python3 tools/extract_boss_art.py` splits them by silhouette into
`assets/bosses/challenge01/` (full-size crops in `assets/bosses/full/`).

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

Heights are set per figure (each sheet fills its own frame); the party is about 60.

## Wiring

- By enemy id in `BossArt` (`src/combat/boss/boss_art.gd`), not in
  `data/enemies/challenges/`, which `tools/build_challenges_data.gd` rewrites.
  IDs, names, stats, rules, rewards, AI, saves and overworld sprites are as before.
- As with the chapter bosses, the renders face left and are never mirrored: the
  opponent stands on the right, the party on the left (mirrored). In Flushing
  mastery, opponents 2 to 4 keep the placeholder art, turned to face the party.
- Turn order: a face cropped from the battle pose.
- Portraits: only the retired boxer speaks (`BOXER`), so only his is used in
  dialogue (`assets/portraits/npc/boxer_neutral.png`). The other seven appear in
  the gallery. None is given to the promoter or bouncer.
- Boss Gallery, Challenge bouts: the selected bout shows its opponent's pose and
  portrait. Previews hold the bout's weapon rule (bare hands; improvised).

## Frames still to draw (facing left)

The supplied pose is idle only; none of these opponents had pose frames before.

- All eight: guard, strike, hit, windup, winded, down.
- The punching poses of mastery_flushing_1 and mastery_whitestone are their idle
  at present: a guard-up idle would read better, with this pose kept as strike.
- Still without any new art: mastery_flushing_2, 3 and 4, mastery_jackson_heights,
  mastery_jamaica, mastery_lic.

Tests: `tests/unit/test_challenge_01.gd`. Screenshots:
`tools/capture_challenge01.gd` (command at its top).
