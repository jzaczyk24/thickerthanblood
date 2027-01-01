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

## Frames still to draw (facing left)

The supplied pose is idle only; none of these opponents had pose frames before.

- All fourteen: guard, strike, hit, windup, winded, down.
- Several idles are punching or reaching poses (mastery_flushing_1, 3 and 4,
  mastery_jamaica, mastery_lic, mastery_jackson_heights, mastery_whitestone): a
  guard-up idle would read better, with the supplied pose kept as strike.

Tests: `tests/unit/test_challenge_art.gd`. Screenshots:
`tools/capture_challenge_art.gd` (command at its top).
