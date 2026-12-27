---
assignment_id: whitestone-08-closeout
objective: Deliver one reproducible review candidate containing the pending Whitestone changes and evidence for independent QA.
current_owner: chatgpt
next_owner: claude
status: handoff
spec_refs: [docs/pt08/INTEGRATION.md, docs/pt08/REVIEW.md, docs/production/scale.md]
branch: claude/project-thread-clg6mr
commit: af0caaf87da59e65faf68e3c400f8180b7e9670f
pr: "#86"
updated_at: 2026-12-27
---

# Claude | Close out Playtest 08

James wants one coherent, playable Mac candidate. Continue from your existing [PR #86](https://github.com/jzaczyk24/thickerthanblood/pull/86). Read AGENTS.md and your integration report first. Treat this brief as the update to the original assignment. Preserve completed work. Do not merge PRs, mark drafts ready or change main.

## 1. Reconcile the outstanding changes

Fetch current refs. Record the actual head and merge base before editing. The following is the inspected state on December 27.

| Source | What the review build should contain |
|---|---|
| main at 358816c | #81 already delivered the approved icon and Before Eleven Audio First B. Main also carries Viktor foundation entries 039–045 in the story bible. Preserve those on integration. |
| [#82](https://github.com/jzaczyk24/thickerthanblood/pull/82) at 3495639 | Playtest 07 systems, placement, return-to-title timing, HUD, navigation, crosswalk and menu fixes. Already inherited by #86, pending main. |
| [#84](https://github.com/jzaczyk24/thickerthanblood/pull/84) at 4bcd8d1 | James approved the calibration study. Preserve the common field scale and the proof files. |
| [#85](https://github.com/jzaczyk24/thickerthanblood/pull/85) at 9fe0bbe plus this brief | Room art, interactions, vehicles, map and combat presentation are inherited through 73a5b35. **9fe0bbe is missing from the inspected #86 head.** It synchronizes the Full Court Press source records in QGIS and LDtk. |
| #86 at af0caaf | Preserve 868e88e's compressed map legend, 1d7ed9d's corrected Jimmy’s apostrophe in both PNG and recipe, and the build record. The signed ZIP was built from 1d7ed9d. |

Use a clean local integration worktree to test the combined tree against current main. Keep the dependency order **#82 → #84 → #85 → #86**. Use the repo's normal branch update process to bring the latest parent into your candidate without rewriting shared history. If using a temporary integration ref, identify it and its exact inputs in the report. Do not replay inherited patches or copy an older generated file over the source fix. Show `git log --left-right --oneline` for the parent and candidate, plus the final runtime diff from 1d7ed9d.

## 2. Resolve or classify each open finding

| Priority | Finding | Acceptance evidence |
|---|---|---|
| P0 | PT08-QA-01, generated geography | Run `bash tools/ttb.sh qgis export` on the combined tree. Expect no tracked diff from regeneration. Check Full Court Press in both source records, export, shop UI and map. Run all validators. The old failed CI run is superseded. Draft #85 skipped its full suite by workflow design. |
| P1 | Sergio's right wall | Your report located a light rectangle near (612,128). Inspect the east wall sampling loop in `docs/pt08/art/paint.cjs` around lines 135–137. Reproduce at 640 × 360, isolate the offending source region and correct the sampling boundary if it is a recipe defect. Regenerate from #86's recipe. Verify only intended bedroom pixels changed and Jimmy's sign survived. If repainting is required, return a marked crop and exact bounds to ChatGPT. Preserve the window, desk tape, shelf patch, drawer and collision. |
| P1 | PT08-QA-03, combat text | Exercise the longest *reachable* non-convoy action log, Volkov intent and party status combinations. Message starts at y 51, boss plate at 85, portraits at 88. Measure actual wrapped text bounds at native size. If they intersect, give the log and boss information separate space without hiding warnings, dropping outcomes or obscuring actors. Add a worst-case layout test. Capture all three movements, the Alex cut and the return to Sergio. Viktor left, Sergio right. |
| P1 | PT08-QA-04, Everybody Eats | Trace AlexKit.run_ultimate through convoy_summary. Current code appears to aggregate contacts and emit one hit per living ally. Verify that invariant before changing totals. Test partial healing, full HP, downed members, unequal damage, multiple contacts and multiple statuses. Count distinct boosted allies if duplicate targets are reachable. Check SP and revive only if the actual move can grant them. Compare displayed totals with resolved hits. Verify full, repeated, step-skip and full-skip playback each apply results once. Keep both black cars and framing. |
| P2 | PT08-QA-02, LDtk warning | Reproduced before the rename. Compare committed map, fresh seed and street inputs in disposable copies. Identify the changed pixels or geometry and check in-game markers, crossings, orientation and discovered destinations. Preserve intentional authored LDtk work. Fix genuine drift at source, or document the exact pre-existing difference with evidence. Verify #86's legend with all discoveries, several objectives and the Close hint. |
| P2 | Shutdown diagnostics | Compare #82 and candidate with identical actions. Separate menu Quit, window close, driver shutdown and dialogue teardown. Investigate dialogue_box.gd around 272, retained resources and audio playback. Resolve regressions and isolate pre-existing issues with reproduction steps. |

## 3. Preserve approved work and flag decisions

- Run the bedroom packing route, Alex's three-person bedside scene, Lou's cart and fridge, and the apartment personal-story interaction. The existing neighbor A art is provisional. No recasting, story flags or new dialogue without James.
- Verify clerk feet (112,177), talk reach 41 and the 46 px counter at Full Court Press. Walk both approaches with Alex. Check barber chairs, both deli cases, Juniper's handwritten menu, Corpodega aisles and Jimmy's cooler, arcade and prices.
- Complete Pinche Gato, including the head-in sedan, Pippo marker, post-fight approach, old man's path and reload. Preserve the 92 × 113 footprint unless playtesting identifies an error.
- The height chart remains a reference. Individual field sprite redraws and the teen/adult style mismatch are art follow-ups. Keep shared 1.25 scale. Preserve portraits, balance, ATB, approved masters, party, victory and level-up screens.
- Track [#83](https://github.com/jzaczyk24/thickerthanblood/pull/83) separately as a proposed story-bible change. Preserve the four solo evenings and Sergio and Tina spending that night apart. [#87](https://github.com/jzaczyk24/thickerthanblood/pull/87) contains reference art, including the cover and four loading screens. Keep it out of runtime and canon. Both change PROJECT_STATE.md. Flag overlapping edits for eventual integration. Do not implement either proposal in this build.

## 4. Test the actual deliverable

Previous evidence from #86 includes 1,224 passing tests, builder parity, 600 resources loaded without docs, 15 rooms with zero height drift, Linux Xvfb samples and a successful Mac launch and quit. Use this as a baseline. Record fresh evidence on the exact candidate. No architecture changes requested.

Run in an isolated profile with disposable saves, Godot 4.8 stable and GL Compatibility. Keep output outside the repository.

```sh
set -eu
OUT="$(mktemp -d)"
echo "$OUT"
git rev-parse HEAD
godot --version
godot --headless --path . --import
bash tools/ttb.sh validate
godot --headless --path . -s res://tools/ci/check_scripts.gd
godot --headless --path . --fixed-fps 60 -s res://tests/run_tests.gd
godot --headless --path . -s res://tests/run_tests.gd -- music street_music_carries
godot --headless --path . --fixed-fps 60 -s res://tests/smoke/street_route.gd -- "$OUT/street.json"
```

On a display-backed host, capture the same native poses as #82. Use Xvfb on Linux if needed and identify the renderer.

```sh
godot --path . --rendering-driver opengl3 --fixed-fps 60 -s res://tests/smoke/scale_capture.gd -- "$OUT/scale"
godot --path . --rendering-driver opengl3 -s res://tests/smoke/interiors_gallery.gd -- "$OUT/rooms"
godot --path . --rendering-driver opengl3 --resolution 640x360 -s res://tests/smoke/menus_gallery.gd -- "$OUT/menus"
godot --path . --rendering-driver opengl3 -s res://tests/smoke/qa_playthrough.gd -- "$OUT/route"
```

Preserve the existing signed ZIP. Produce a separately named signed, notarized and stapled universal Mac ZIP for changed runtime content using the established export workflow. If only metadata changed, verify exported payload equivalence and document whether the existing build is reusable. Test a fresh unzip. Check icon, audible title, New Game, first street fight, save, Continue, return to title and shutdown. Exercise a physical controller if available. Mark unavailable hardware checks BLOCKED. A connected receiver alone is insufficient evidence.

## 5. Deliver once

- Update #86 and docs/pt08/INTEGRATION.md with exact tested commit, parent revisions, changed files, build location, SHA-256, CI, test counts and residual risks. Record which checks ran against the signed app.
- Package one compact QA archive with an index for 08-01 through 08-09, paired native PNGs, wall crop, combat clips or frame sequences, scale JSON, controller observations, route report, audio CSV and logs. Include the actual evidence so Antigravity can review it without installing Godot or troubleshooting a VM. Label synthetic, Xvfb and real Mac evidence separately.
- Return a short PASS / HOLD / BLOCKED recommendation, evidence per finding, and only unresolved decisions for James. Do not represent independent QA as complete. James retains merge authority.
