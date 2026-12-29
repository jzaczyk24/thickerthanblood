# FL02: the trip from the Q14 to the arcade (systems preview)

Branch `claude/project-thread-6iiqjg`, 2026-12-29. Compared against the signed
DEV FL01 build `7cc7c42`, which was `main` when work started. **This is a
systems preview:** it was written before the FL02 art and audio arrived. They are
in now; see the next section for the candidate and its evidence.

## Signed candidate with the art and audio (2026-12-29, `52257a4e`)

ChatGPT's art and audio ([FL02_ASSETS.md](FL02_ASSETS.md), PR 95) is wired in.
PR 97. For James to play; James merges.

**Fixed while checking.** A walker's sideways shift was taken off twice, so it
fed itself: passers-by drifted from the sidewalk into the eastbound lane (the
arriving Q14 stood about 13 s waiting for them) and crosswalk walkers did not
hold the paint. Two tests hold the fix. The bus now pulls out after 2.5 s.

**Build.** `ThickerThanBlood-DEV-FL02-52257a4e-signed.zip`, 139,973,722 bytes,
SHA-256 `827b13915af2df25c74f4ea772b2c6bce28a636c35a49c70f3e33fd377fad672`.
Extracted with `ditto`: `codesign --verify --deep --strict`, `stapler validate`
and `spctl` (Notarized Developer ID) pass. The app itself launched and kept
running on a throwaway profile; James's saves were unchanged.

**Tests** (James's Mac, saves isolated): `ttb.sh validate` passed; full suite
1283 passed, 0 failed. Traffic soak: nobody driven into, longest queue 3, no
stalls, 24 face-on-face events over half a second.

**Frame times** (M4 Pro, Mac16,8, rendered, vsync off, at Main and Roosevelt,
ms as average / 95th / worst, median of three; load about 3). Budget 16.7.

| Density | Frame times |
|---|---|
| Off | 2.27 / 4.93 / 5.82 |
| Low | 2.54 / 5.41 / 7.79 |
| Normal | 2.30 / 4.58 / 5.72 |
| High | 2.56 / 5.53 / 7.16 |

**Checked from the signed app's pack** (run with the Godot 4.8 binary, scripted):
six street pieces, curb papers, delivery stack, 22 vehicle views with both sedan
paints, `traffic.json`, nine looping beds, three events; wheel marks and bus
doors on the side views; arcade floor, four counters, staff and props over
repeated visits; staggered reaches; one to three browsers clear of the aisle;
Q14 to Whitestone and back with party, car state and no duplicates; one bed
leading at 0 dB, a second at -12 dB, the departure at 0 dB, passes at -4 dB.

**Footage** (on James's Mac, `~/Downloads/ttb-fl02-52257a4e-footage/`): A to E in
one scripted run and F, Normal density, with game audio, 1280x720 (2x). Run from
the pack, not the packaged program; scripted input.

**Solid cars** (James, 2026-12-29, after the build above). A vehicle's footprint
is now on the world layer: the brothers stop at it, and it waits while he is
against it. Soak: neither brother inside a vehicle (0 of 9230 ticks), nobody
driven into; where a standing car held him he could still walk away. Full suite
1284 passed, 0 failed. A standing queue now blocks the way until it moves. The
footage above was recorded before this change. James reports the controller is
good, so that check is closed.

### Open

- The signed app's window has not been seen: no DEV label, slice menu or Flushing
  entry was confirmed on the packaged program itself.
- The build shows no DEV word or commit on screen. The title has Development
  Slices; the commit is in the file name and `build_info.json`.
- Nothing was listened to. Keyboard by hand untested.
- Whitestone stop: walking right up to the pole can select the 2002 route sign
  instead of "Wait for the Q14". From where you step off, it works.
- Development build: the Flushing guides overlay shows for one faint frame on
  entering the street, although switched off.
- East roof run: the same air conditioning unit repeats, as the art notes flag.
- Walkers still overlap each other, and the brothers, at times.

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

## Earlier signed build (systems preview)

At `3f0c8f03`: codesign, stapler and Gatekeeper (notarized Developer ID)
passed; the production export has nothing from `src/dev` or `data/dev`. That
build showed passers-by covering Alex at the stop. `0ad2818a` makes them pass
behind (a test holds it); its rebuild is separate.

## Evidence

In the project files under `fl02/`: `baseline/` and `preview/` hold A to F
frames at 640x360 (seeded jumps). `preview_walk.mp4` is A to E walked in one
run with no teleports, Normal density, scripted keyboard input, silent. F is
covered by the Q14 round-trip tests and frames.
