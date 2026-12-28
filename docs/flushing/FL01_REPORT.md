# FL01: Flushing foundations and development build

Branch `claude/project-thread-2w2agu`, 2026-12-28. Not to be merged before James has played
the development build.

## What is in it

- **Development build** (ADR 0047): title row "Development Slices", twelve slices labeled
  Playable, In Development or Blockout, each with its own save in `user://dev/`; a
  Development page in the pause menu. Production exports leave out `src/dev/` and `data/dev/`
  (checked by exporting both presets' packs).
- **Flushing** (ADR 0048): Northern Blvd to the Kissena junction, College Point Blvd to Union
  St, with 37th, 38th, 39th, 40th Rd, Roosevelt and 41st; Prince and Main; the LIRR crossing;
  four 7 entrances (reserved, not rideable); loading court with two alleys.
- **Arcade:** ground floor with a Roosevelt and a Main St entrance, pool hall, travel agency
  and two office shells upstairs, basement restaurant shell, service corridor to the court.
  Two upstairs windows have a "Look out" prompt with a PLACEHOLDER line.
- **Q14:** boarding prompt at 150th St in Whitestone and at Roosevelt and Union. No fare.
- **Crowd:** ambient, non-blocking; Low, Normal, High.
- **Map:** subway marks, known landmarks, pages for a long place list.
- **Combat:** the existing bouncer, lessons and mastery bout are untouched; the Development
  page starts optional two, three and four enemy test fights.

## Walk times (measured by driving the player)

| Route | Walk | Run |
|---|---|---|
| Northern Blvd to the Kissena junction | 139 s | 87 s |
| Main and Roosevelt to Prince St | 42 s | 26 s |
| Main and Roosevelt to the loading court | 52 s | 33 s |
| Primary exploration loop | 476 s | 298 s |

The loop: Main and Roosevelt, north to Northern, west to Prince, south to 40th Rd, east to
Main, Roosevelt, east to Union, 39th, back to Main and Roosevelt.
Reproduce: `godot --headless --path . --fixed-fps 60 -s res://tools/measure_flushing.gd`.

## Performance

Cloud container, 4 cores, **no GPU** (software renderer), 1280x720, standing at Main and
Roosevelt. These are not Mac figures.

| Density | People nearby | Frame average | 95th | Worst |
|---|---|---|---|---|
| Off | 0 | 11.8 ms | 13.8 ms | 18.2 ms |
| Low | 8 | 12.1 ms | 14.2 ms | 20.7 ms |
| Normal | 16 | 12.1 ms | 14.5 ms | 20.2 ms |
| High | 28 | 13.2 ms | 17.4 ms | 29.9 ms |

Headless (game logic, frame-capped) showed no difference between densities.

On James's Mac (M4 Pro, rendered, default window, two runs of the signed build's source at
dd80edf): averages 1.8 to 7.1 ms and 95th percentiles 3.6 to 12.2 ms at every density, well
inside 16.7 ms. Each run had one worst frame over it (23.2 and 28.7 ms). Run-to-run swing was
larger than the difference between densities, so the crowd's own cost isn't isolated.

**Controller:** James reported on 2026-12-28 that a Steam Pro controller worked well. To measure again: `godot --path . --disable-vsync -s res://tools/perf_flushing.gd`.

## Tests

Full suite: 1260 passed, 0 failed. New: `tests/unit/test_dev_slices.gd` and
`tests/unit/test_flushing.gd` (save isolation, repeated switching, production gating, every
arcade door walked into, both entrances and all floors, Q14 round trip, save data, crowd
limits and no collision, map, fight return). Changed to match the brief: the title menu
tests (old "DEV:" rows are gone), the Flushing place list and the walkable scene count.

## For James to decide or check

1. **Real names.** Decided by James on 2026-12-28: keep Modell's and RKO Keith's, since
   neither business still operates. The Modell's brand itself was bought in 2020 and is used
   for online sales, so it is worth another look before a public release.
2. **Q14.** The stop list found is the pre-2010 route (terminus Roosevelt Av and Union St).
   No dated 2002 map was found. There is no fare.
3. **Whitestone pole.** The Q14 boarding point by the waiting woman is a prompt with no
   drawn pole, because Whitestone is frozen. Add one?
4. **Stand-in lines** (all marked or functional): "Take the Q14 to Flushing/Whitestone.",
   "Wait for the Q14", storefronts' existing closed line, the upstairs window PLACEHOLDER.
5. **Arcade layout** is my design; say what to move.
6. **Scale.** Walking the whole area takes a while (the loop is 8 minutes). If Main St feels
   long, the builder can shorten it.

Art and sound wanted: [art request](FL01_ART_REQUEST.md), [audio request](FL01_AUDIO_REQUEST.md).
Screenshots and the overview map: [screenshots](screenshots/).
