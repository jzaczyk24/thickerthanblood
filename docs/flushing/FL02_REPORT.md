# FL02: the trip from the Q14 to the arcade (systems preview)

Branch `claude/project-thread-6iiqjg`, 2026-12-29. Compared against the signed
DEV FL01 build `7cc7c42`, which was `main` when work started. **This is a
systems preview:** no FL02 art or audio has arrived, so vehicles, counter staff
and street edges are stand-ins. Not to be merged before James has played it.

## Art and audio integrated (2026-12-29)

The systems preview below merged as PR 96. ChatGPT's art and audio
([FL02_ASSETS.md](FL02_ASSETS.md), PR 95) is now wired in: street pieces and the
two curb accents, vehicle views (sedans in two paints), counters with props and
floor wear, vendors on their own frame times, shopper and student browsers, nine
beds and three street cues. Full suite 1281 passed, 0 failed; `ttb.sh validate`
passed. Soak: nobody driven into, longest queue 4, no stalls, 19 face-on-face
events over half a second. Frames are in the project files at `fl02/art/`
(seeded jumps, software renderer). **Still open:** a signed build with this art,
its Mac frame times, sound by ear, bus wheels against heads, the route display,
and the repeated AC units on the east roof that the art notes flag.

## What changed

- **Q14 stop:** Sergio steps off 48 px further west and Alex stands beside him,
  both clear of the pole. A real ride shows a Q14 standing, then pulling out.
  The camera is unchanged: the north-side shops are 304 px above the stop and the
  view reaches 180 px, so a small lead would not show them.
- **Traffic:** two lanes each on Roosevelt and Main, taking turns at the
  crossing, queueing, and waiting for the brothers and for walkers in the road.
- **Crowd:** opposite ways keep to their own side, followers queue instead of
  walking through each other, doors wait until clear, nobody wears a neighbour's
  look, walkers pass round the brothers and the north stair mouths, and crossing
  Roosevelt and Main uses the painted crosswalks.
- **Arcade:** four counters with a vendor behind each, sorted with everyone;
  one, two or three browsers at Low, Normal and High.
- **Street edges:** stand-in shop sides on Main and roof edges along Roosevelt.
- **Sound:** one lead bed and one quiet one where zones overlap, never the same
  bed twice, OGG looping set, missing files logged once in development.
  `q14_depart`, `car_pass_01` and `car_pass_02` play from
  `assets/audio/flushing/events/` when present.
- **Development only:** "Flushing guides" in the Development page (lanes, stop
  lines, reserved ground, counts); the Flushing slice repeats with seed 2002.

## Checks

| Check | FL01 `7cc7c42` | FL02 |
|---|---|---|
| Full suite | 1265 passed, 0 failed | 1279 passed, 0 failed (before a last crowd-spacing change; the 31 Flushing tests were re-run after it) |
| Primary loop, walk / run | 476 s / 298 s | 476 s / 298 s |

Traffic soak (`tools/soak_flushing.gd`): diagonal runs, 20 double-backs, a
minute standing in a lane, 20 s in the crossing, pause and five scene changes.
No vehicle moved into anyone; longest queue 3 to 4; eastbound moving 0.8 s
after the lane cleared; no stalls. The brothers can walk through a standing
vehicle (vehicles have no body). Walkers were face on face for over half a
second 25 times in the run.

The exit warning (4 objects, 2 resources) is the music stream still playing when
the test harness quits. It is the same on FL01.

### Frame times

Cloud container, software renderer (no GPU), 1280x720, at Main and Roosevelt,
milliseconds as average / 95th / worst, median of three runs. FL01's first run
overlapped other work and is left out. These are not Mac figures.

| Density | FL01 | FL02 |
|---|---|---|
| Off | 20.1 / 24.1 / 31.1 | 19.4 / 22.8 / 29.0 |
| Low | 20.3 / 23.8 / 28.3 | 21.2 / 25.3 / 29.7 |
| Normal | 20.7 / 23.9 / 30.7 | 21.3 / 24.9 / 29.0 |
| High | 21.3 / 24.8 / 31.7 | 23.9 / 28.5 / 36.2 |

On James's Mac (M4 Pro, Mac16,8), rendered, vsync off, at `3f0c8f03`, same
layout, median of three runs. The Mac was not fully quiet (load about 2 to 4).

| Density | FL01 | FL02 |
|---|---|---|
| Off | 2.71 / 5.70 / 6.49 | 2.55 / 5.45 / 5.98 |
| Low | 2.54 / 5.33 / 6.24 | 2.71 / 5.50 / 6.33 |
| Normal | 2.60 / 5.52 / 6.56 | 2.86 / 5.73 / 6.91 |
| High | 2.71 / 5.55 / 8.51 | 2.99 / 5.70 / 6.83 |

All are well inside the 16.7 ms target.

## Signed build

At `3f0c8f03`: codesign, stapler and Gatekeeper (notarized Developer ID)
passed; the production export has nothing from `src/dev` or `data/dev`. That
build showed passers-by covering Alex at the stop. `0ad2818a` makes them pass
behind (a test holds it); its rebuild is separate.

## Evidence

In the project files under `fl02/`: `baseline/` and `preview/` hold A to F
frames at 640x360 (seeded jumps). `preview_walk.mp4` is A to E walked in one
run with no teleports, Normal density, scripted keyboard input, silent. F is
covered by the Q14 round-trip tests and frames.

## Not done or not tested

- Art and audio from ChatGPT: all stand-ins.
- Keyboard and Steam controller by hand, sound by ear, OGG looping.
- The packaged app's window was not seen; the title, slice and pause page were
  checked by running its pack with the Godot binary and simulated keys.
- Vehicles go straight only. Traffic is only on this stretch of Roosevelt and Main.
- Walkers still overlap at times where they cross, mostly on Main's narrow
  sidewalks.
