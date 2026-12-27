---
assignment_id: whitestone-08-closeout
objective: Deliver one reproducible review candidate containing the pending Whitestone changes and evidence for independent QA.
current_owner: claude
next_owner: antigravity
status: review
spec_refs: [docs/handoffs/Whitestone-08-Claude-Closeout.md, docs/pt08/REVIEW.md, docs/production/scale.md]
branch: claude/project-thread-clg6mr
commit: 8da1fa7e918bf5f3598565c8de0f18c24104ae51
pr: "#86"
updated_at: 2026-12-27
---

# Playtest 08 integration and closeout

**Recommendation: HOLD.** Nothing found blocks the merge, but the signed app has not been seen or
played on a Mac, no controller has been tried, and independent QA has not run.

## Candidate and parents

- Tested runtime: 8da1fa7. Later commits on this branch are documentation only.
- Stack #82 (3495639) → #84 (4bcd8d1) → #85 (e407fb7: room art, 9fe0bbe source landmarks, brief) → #86.
  #85's new commits were merged in (98feb62); nothing rebased or replayed.
- Main (358816c) merges cleanly into the candidate. It differs only in `docs/STORY_BIBLE.md`.
  Checked in a temporary local merge; not pushed.
- #83 and #87 are not in this build. Both edit `PROJECT_STATE.md`, so expect a small merge there.
- Since 1d7ed9d the runtime changes are `sergio_room.png`, `whitestone_map.png`, three LDtk levels,
  `landmarks.geojson`, `boss_hud.gd` and `combat_scene.gd`.

## Signed Mac build

- `~/Downloads/ThickerThanBlood-playtest-08-8da1fa7-signed.zip`, 129,553,729 bytes.
- SHA-256 `ada777609364240f17e5ddc9f3ce48c5892282cb8b273b55473dd3f11df92c6d`
- macOS 27.4, Apple M4 Pro, Godot 4.8 stable. Universal; signed, notarized, stapled.
- PASS on a fresh unzip: Gatekeeper, staple, signature, launch on GL Compatibility, clean quit
  (status 0), icon identical to `docs/pt07/icon/Blood.icns`.
- BLOCKED: title on screen and audible, New Game, first fight, save, Continue, return to title
  (app-control request timed out) and physical controller (only a receiver is plugged in).

## Findings

| Finding | Result and evidence |
|---|---|
| PT08-QA-01 geography | PASS. `ttb.sh qgis export` leaves no diff; validators 0 problems; both source records say Full Court Press. |
| Sergio's wall | FIXED in the recipe (`paint.cjs`): the rebuilt wall now takes each column's tone from the wall above. Only pixels x 504-639, y 128-187 changed; Jimmy's sign unchanged. |
| PT08-QA-03 combat text | FIXED. 82 of about 18,500 simulated Gantry log lines wrapped to 3 rows and ran into the boss overlay. The log now tightens, then drops to 8 px, above y 85. Test in `test_gantry.gd`. |
| Cut to Alex (found here) | FIXED. The phase-break banners covered both portraits for longer than the 1.2 s cut, so it was never seen. The cut now counts down after the banners clear. Test added. |
| PT08-QA-04 Everybody Eats | PASS, no change. One hit per foe and standing ally; line totals equal HP actually moved with partial, full and downed allies and unequal damage. It grants no SP or revival. Normal, step-skip, full-skip and a second use each resolve once. The one-line summary omits notes and turn-tick damage. |
| PT08-QA-02 LDtk warning | FIXED. The LDtk copy lagged `tools/data`: Pinche Gato backyard, 12th Road driveway, 150th crossing codes. Those cells, one spot and the map image updated; art layers untouched; round trip exact, no warning. |
| Shutdown diagnostics | Pre-existing. Title music still playing at quit leaves 2 resources (4 objects); #82 does the same (6 runs each of quit, menu Quit, window close, dialogue). Full-suite exit warnings are identical on #82 and candidate. Intermittent on the Mac too. |

## Tests (Linux, Godot 4.8 stable)

- Full suite on 8da1fa7: 1227 passed, 0 failed. Same suite on #82: 1222 passed, 0 failed.
- `ttb.sh validate` clean; `check_scripts.gd` 0 failed.
- On b8354e6 (before the Alex-cut change): `music street_music_carries` 1 passed; `street_route.gd` passed.
- Xvfb, GL Compatibility: scale capture 15 rooms, 0 drift; New Game to Continue route 0 failures;
  interiors, menus, Gantry and Everybody Eats captured. Frames were sampled, not all reviewed.
- A macOS-preset pack loaded 600 resources without `docs/` (run on 868e88e).

## Evidence archive

`playtest08-qa-evidence.zip` in the project files (115,308,850 bytes, SHA-256
`4869f2d67e3bc6cfd2287df8c5235c19a2e6c5b1d10b30b05e7d5a0fdd08032a`). `INDEX.md` inside maps it to
08-01…08-09 and labels synthetic and Xvfb evidence. Not committed: the repository is public.

## Residual risks and follow-ups

- Nobody has heard the audio or used a controller.
- Field sprite redraws, the teen and adult style mismatch and the provisional apartment neighbor
  remain art follow-ups.
- The map legend shows "+N more in Side stories" when everything does not fit.
