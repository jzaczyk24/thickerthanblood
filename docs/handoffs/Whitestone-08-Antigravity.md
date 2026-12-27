---
assignment_id: whitestone-08-independent-qa
objective: Independently verify Playtest 08 on screen and with real inputs before James reviews it.
current_owner: chatgpt
next_owner: antigravity
status: review
spec_refs: [docs/pt08/REVIEW.md, docs/production/scale.md, tools/data/scale/landmarks.json]
branch: art/pt08-interiors
commit: 4d81826d8bd002087b8cccb83654a7cf467b0900
pr: "#85"
updated_at: 2026-12-27
---

# Antigravity | Playtest 08 independent QA

Start now on the frozen candidate while Claude works separately. Return a verdict with native evidence. Keep the review read-only. Route integration defects to Claude and artwork defects to ChatGPT. James decides creative questions and merge.

## Builds and independence

| Run | Revision | Purpose |
|---|---|---|
| A | [#82 at 3495639](https://github.com/jzaczyk24/thickerthanblood/commit/34956390a02553dd4d0497533171b96b0655d155) | Playtest 07 visual baseline |
| B | [#85 at 4d81826](https://github.com/jzaczyk24/thickerthanblood/commit/4d81826d8bd002087b8cccb83654a7cf467b0900) | First Playtest 08 candidate |
| C | Claude's supplied fix SHA and build checksum | Retest affected areas and adjacent routes |

Use clean, separate worktrees and disposable Godot user data for each run. Verify the resolved user directory before launching a driver. Never overwrite the personal save. Record commit, OS, engine, renderer, resolution, controller and build checksum. Use Godot 4.8 stable, GL Compatibility, 640 × 360 native and 1280 × 720 integer display. Capture your first impressions before opening the production gallery.

## Files modified, decisions and prior results

No source edits or architectural decisions assigned. Review the staged room art, actor placement, vehicle collision, combat HUD, boss portraits and map. The producer reported 1,223 passing tests, 33 in-range landmarks and zero height drift. The earlier renderer aborted. Its software composites omit live effects, clipping and HUD. Treat all results as claims to verify. Compare any shutdown leaks, dialogue cleanup errors and street-music timing failures to A.

## Reproduce on a display

Run once per revision from its repository root. Use a different output directory each time. The final four commands require a display. Keep native PNGs, console logs, measured JSON, transcript and audio CSV. Record an unavailable display or controller as BLOCKED for those checks and continue the others.

```sh
OUT="$(mktemp -d)"
echo "$OUT"
git rev-parse HEAD
godot --version
godot --headless --path . --import
godot --headless --path . --fixed-fps 60 -s res://tests/run_tests.gd
godot --headless --path . -s res://tests/run_tests.gd -- music street_music_carries
godot --headless --path . --fixed-fps 60 -s res://tests/smoke/street_route.gd -- "$OUT/street.json"
godot --path . --rendering-driver opengl3 --fixed-fps 60 -s res://tests/smoke/scale_capture.gd -- "$OUT/scale"
godot --path . --rendering-driver opengl3 -s res://tests/smoke/interiors_gallery.gd -- "$OUT/rooms"
godot --path . --rendering-driver opengl3 --resolution 640x360 -s res://tests/smoke/menus_gallery.gd -- "$OUT/menus"
godot --path . --rendering-driver opengl3 -s res://tests/smoke/qa_playthrough.gd -- "$OUT/route"
```

## Acceptance matrix

| ID | Test and evidence required |
|---|---|
| 08-01 | Walk all 15 room variants. Match camera and pose across A and B. Check actual feet, hand reach, light direction, hard edges, shadows, depth sorting, follower clearance and exits. Measure visible furniture separately from the landmark JSON. Provide clean and annotated frames. |
| 08-02 | In Sergio's room inspect the 25 px mattress edge, bed footprint, newly walkable floor at (560,280), drawer, tape, bag removal and window car. Play through Alex's three-person bed scene and inspect the Malba reflection. |
| 08-03 | At Full Court Press read all three names, inspect the jerseys for real logos, approach the clerk from both sides and buy gear. Confirm shoulders clear the counter, register clears the face and mirror behaves while walking. |
| 08-04 | Check barber stations, older barber and chair overlap. Compare Juniper's menu wall and counter to the separate western deli. Walk each Corpodega aisle with Alex. Verify Jimmy's price board, bottled drinks and arcade remain legible and the tables are usable. Inspect the Morales apartment NPC and Lou's fridge and handles. |
| 08-05 | Complete Pinche Gato through rescue and reload. Film the head-in sedan, sidewalk, cat marker, both escape routes, old man's approach, and nearby crossings. Check for phantom collision at the old car edges. |
| 08-06 | Record Everybody Eats at normal speed, repeat, single-step skip and full skip. Capture entrance, impact and exit. Verify two black luxury sedans, transparent edges, one impact, correct totals, legible popups and no stale result. Check whether a fresh viewer can identify actor, action and effect immediately. |
| 08-07 | Walk all three Gantry movements. Verify Viktor left, Sergio right and Alex's brief cut on Sergio's side. Capture the longest intent, marked targets, phase break and overlapping status effects. Confirm queue, result, boss and damage text never obscure one another. |
| 08-08 | Open the map on the street and inside, early and with all discoveries plus an objective. Check names, crossings, orientation, legend overflow and controller close. Verify party, level-up, victory, icon, Audio First B, street continuity and return to title. |
| 08-09 | Launch Claude's actual exported Mac build, check New Game, save, Continue, controller and clean shutdown. Repeat failed checks against C. Record any source versus export differences. |

## Return to James

Provide a one-page **PASS / HOLD / BLOCKED** recommendation with exact counts and a list of untested scenarios. Pair before left and after right at native resolution. Attach original frames and short clips with timestamps. Give each defect an ID, severity, scene, build, input sequence, expected and actual behavior, frequency, evidence link, baseline status and owner. Distinguish reproducible defects from creative preferences.

Hold for crashes, lost progress, blocked routes, broken interactions, double results or unreadable critical combat information. Keep unverified display and controller checks open. Retest fixes against their exact SHA. Do not merge or silently change the candidate.
