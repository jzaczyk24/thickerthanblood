---
assignment_id: whitestone-08-integration
objective: Verify the candidate in Godot, fix integration defects and deliver a playable Mac review build.
current_owner: chatgpt
next_owner: claude
status: handoff
spec_refs: [docs/pt08/REVIEW.md, docs/production/scale.md, docs/adr/0028-map-character-and-vehicle-scale.md]
branch: art/pt08-interiors
commit: 4d81826d8bd002087b8cccb83654a7cf467b0900
pr: "#85"
updated_at: 2026-12-27
---

# Claude | Playtest 08 integration

James approved the calibration room, cast height targets and **Full Court Press**. Your assignment is to make the staged work play correctly, preserve the story and deliver a build James can judge with a controller. ChatGPT owns replacement art. Antigravity owns independent QA. James owns creative approval and merge.

## Start here

Read AGENTS.md, docs/PROJECT_STATE.md, [production notes](../pt08/REVIEW.md) and [room comparisons](../pt08/gallery/README.md). Check the live stack [82](https://github.com/jzaczyk24/thickerthanblood/pull/82) → [84](https://github.com/jzaczyk24/thickerthanblood/pull/84) → [85](https://github.com/jzaczyk24/thickerthanblood/pull/85). The candidate already includes the earlier work. Use an isolated branch off the current #85 head. Record the fork SHA and any runtime differences from 4d81826. Keep the original candidate available for Antigravity. No merges, rebases of shared branches or duplicate cherry-picks.

## Files modified and prior evidence

The candidate changes assets/pt08, scene builders, room scenes, scale data, clothing shop and neighborhood resources, combat_scene.gd, boss_hud.gd and neighborhood_map_page.gd. Editable recipes and atlases live in docs/pt08/art. No new architectural decision.

The prior headless run reported 1,223 passed and 0 failed. All 33 declared landmarks passed across 15 scenes and 54 standing samples. The street route reported no stalls or pops. The available images are software composites. Display launch aborted on the production host. An accelerated music continuity check initially failed and passed on rerun. Dialogue disposal and exit resource diagnostics also appeared on an earlier build.

## Work in priority order

1. **Boot and scene parity.** Verify import, launch, New Game and Continue in Godot 4.8 stable with GL Compatibility. Regenerate the affected scenes in a disposable worktree using the prologue, Whitestone, clothing, bodega and pizzeria builders. Compare resources, transforms, pivots, solids and triggers. Keep generated ID churn out of the patch. Check that an export resolves every new asset without relying on docs files at runtime.
2. **Sergio's room.** The twin including rails occupies 56 × 50 at (538,201). Its foot ends at y 251 and its mattress edge is y 226. Check blocked corners and open floor at (560,280). Walk to the closet, drawer, tape and bag. Check item removal, shelf patch, window and Ettore entrance. Preserve Alex's three-person bed staging. Keep the shared 1.25 field scale. Individual height targets remain art references. Flag mismatches with a screenshot and measured pixels.
3. **Shops and people.** Full Court Press must agree across sign, map and shop UI. Clerk feet are (112,177), talk reach 41, counter floor 212. Verify approach from both ends, shoulder visibility, register overlap, mirror, follower and exit. Check the older barber between chairs, grounded cases in both delis, Corpodega aisles, Jimmy's readable menu beside the cooler and arcade, and the Morales personal-story NPC. The neighbor sprite is a visual stand-in. Keep its dialogue, identity and flags intact. Cooler and arcade are scenery.
4. **Driveway.** The sedan faces the yard. Verify the 92 × 113 footprint, centerline, Pippo marker and interaction before and after the fight, both escape paths, the old man's route and save/reload after rescue. Preserve quest timing and rewards.
5. **Combat and map.** Verify one Everybody Eats result for normal playback, repeats, step skips and full skips. Compare totals to resolved hits and ensure individual numbers stay readable. Check long move descriptions, Gantry target warnings and status lines against the queue and popups. Viktor belongs left, Sergio right. Alex briefly replaces Sergio. Preserve the existing frame data order, timing and score. Check map legend overflow with all shops discovered and an active objective. Preserve map controls, party, level-up, victory, icon and Before Eleven Audio First B.
6. **Resolve confirmed regressions.** Add focused tests for each fix. Compare disposal, leak and audio diagnostics to #82 under identical conditions before attributing them to this change. Do not weaken tests or alter combat balance to achieve a pass. Return art defects with scene, location, crop and expected dimensions.

## Tests and delivery

Run from an isolated checkout with disposable user data and no access to James's live save.

```sh
OUT="$(mktemp -d)"
godot --headless --path . --import
godot --headless --path . --fixed-fps 60 -s res://tests/run_tests.gd
godot --headless --path . -s res://tests/run_tests.gd -- music street_music_carries
godot --headless --path . --fixed-fps 60 -s res://tests/smoke/street_route.gd -- "$OUT/street.json"
```

Then run the display-backed checks in [Antigravity's brief](Whitestone-08-Antigravity.md) on your candidate. Follow the existing Mac export process and test the exported app. Report any signing or launch limitation precisely.

- [ ] Supply the build location, SHA-256, commit, OS, renderer and controller used.
- [ ] List changed files, exact test counts, reproducible defects, residual diagnostics and the fix PR if changes were needed.
- [ ] Give Antigravity the exact build and affected scenarios for retest. Preserve the baseline report.
- [ ] Return a merge recommendation to James. Hold for his decision.
