# Boss art in battle

James's approved renders are in `source/art/boss_review/` and `source/art/viktor_02/`
(never modified).
`python3 tools/extract_boss_art.py` cuts them into `assets/bosses/` (needs
Pillow; then `godot --headless --path . --import`):

| Folder | What |
|---|---|
| `full/` | full-size transparent crops, for reference and new art (not imported) |
| `chapter/` | the four chapter bosses at battle scale: foreman, boxer, burgundy, umbrella |
| `viktor/` | one 4x2 sheet per movement, supplied finished (PR 132). The script does not write these |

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

PR 132 supplies every pose of all three movements in 48x64 cells facing left; the idle
cells are the earlier ones. Sources and the cell mapping: `source/art/viktor_02/README.md`.
Mechanics, portraits, music and staging are unchanged, and the finale's storyboard still
uses the earlier art. The override is by character id in `BossArt`; the data under
`data/bosses/volkov/` is as before.

The fight asks for guard, strike, hit, winded, down and (in the finale's staging) sleeves.
Nothing asks for tie, beckon, blood, crouch, lunge, point or shout yet, so those frames
are drawn but never shown.

## Frames still to draw (facing left, same design as the renders)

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
