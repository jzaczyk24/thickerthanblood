# Boss art in battle

James's approved renders are in `source/art/boss_review/` (never modified).
`python3 tools/extract_boss_art.py` cuts them into `assets/bosses/` (needs
Pillow; then `godot --headless --path . --import`):

| Folder | What |
|---|---|
| `full/` | full-size transparent crops, for reference and new art (not imported) |
| `chapter/` | the four chapter bosses at battle scale: foreman, boxer, burgundy, umbrella |
| `viktor/` | one 4x2 sheet per movement: the new pose plus the earlier frames |

All figures use one scale (12 source pixels per battle pixel) in 48x64 cells,
so they stand next to the party's sprites as drawn.

## Sides

The renders face left and are never mirrored, so a fight against one puts the
boss on the right and the party on the left (as the Gantry storyboard does).
`CombatScene` decides this from the sheet's `faces_left` metadata
(`BossArt`, `src/combat/boss/boss_art.gd`). In those fights the party sprites
are mirrored (their jersey lettering reverses), as are Alex's call shots, and
the boss overlay moves to the right. Other fights are unchanged.

## Viktor's movements

| Movement | New render used for |
|---|---|
| I · Just Business | idle |
| II · Collateral Damage | idle, guard |
| III · His Father's Son | idle, winded |

Every other pose keeps the earlier frame, mirrored to face left. Mechanics,
portraits, music and staging are unchanged, and the finale's storyboard still
uses the earlier art. The override is by character id in `BossArt`; the data
under `data/bosses/volkov/` is as before.

## Frames still to draw (facing left, same design as the renders)

- Viktor I: guard, strike, hit, tie, beckon, sleeves, blood
- Viktor II: strike, hit, crouch, lunge, winded, point
- Viktor III: guard, strike, hit, shout, lunge, down
- Each chapter boss (idle only today): guard, strike, hit, windup, winded, down

## Boss Gallery

Development builds: title, Development Slices, **Boss Gallery / Battle
Preview**. Chapter bosses (named PLACEHOLDER, with the underground champion's
stats and moves until James assigns encounters), each Viktor movement, the
complete encounter, and the challenge bouts. The party is the `main_story`
preset's copy. When a fight ends: Retry or back to the gallery; during it, Pause,
Development (Restart this slice / Return to slice selector). No save is touched.

Screenshots: `tools/capture_bosses.gd` (command at its top). Challenge opponents:
[CHALLENGES_ART.md](CHALLENGES_ART.md).
