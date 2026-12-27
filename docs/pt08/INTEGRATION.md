---
assignment_id: whitestone-08-integration
objective: Verify the candidate in Godot, fix integration defects and deliver a playable Mac review build.
current_owner: claude
next_owner: antigravity
status: review
spec_refs: [docs/handoffs/Whitestone-08-Claude.md, docs/pt08/REVIEW.md]
branch: claude/project-thread-clg6mr
commit: 1d7ed9dc8f13008638b3c23105702b14eb1918d1
pr: "#86"
updated_at: 2026-12-27
---

# Playtest 08 integration report

Forked from #85 at 73a5b35, which differs from 4d81826 only in the two handoff briefs.

## Build

- `~/Downloads/ThickerThanBlood-playtest-08-1d7ed9d-signed.zip` on James's Mac (129,551,914 bytes).
- SHA-256 `333c59d15ba88a10ad42d13d34d71cf8784c0f6ddc2f36fd89b0fe7e8d4a282b`
- Commit 1d7ed9d. macOS 27.4 (26D5036g), Apple M4 Pro, Godot 4.8 stable. Universal, signed, notarized, stapled.
- Checked on a fresh unzip: Gatekeeper accepts it, it launches on the GL Compatibility renderer
  (OpenGL 4.1 Metal), runs, quits with status 0, no errors or warnings in its log.
- **Not checked on the Mac:** title screen on screen, New Game, save and Continue, anything visual
  or audible, controller. A Steam Controller receiver was plugged in; no controller was tested.

## Fix

The map legend ran through the Close hint and off the screen with every place found and several
side stories active. Rows now tighten only when needed, whole objectives are written in story
order and the rest are counted ("+2 more in Side stories"). Test in `test_map_context.gd`.

## Tests (Linux, Godot 4.8 stable)

- Full suite: 1224 passed, 0 failed (#85 alone: 1223 passed, 0 failed).
- `music street_music_carries`: 1 passed. `street_route.gd`: no stuck points or pops.
- Builders (prologue, Whitestone, clothing, bodega, pizzeria) regenerate scenes equal to the
  checked-in ones apart from generated ids.
- A macOS-preset pack loads 600 scenes, resources and images with `docs/` absent.
- Under Xvfb (GL Compatibility, software rendering): scale capture 15 rooms, 0 drift; interiors,
  menus, Everybody Eats, Gantry and the New Game to Continue route (0 failures), looked at on
  sampled frames.
- "2 resources still in use" at menu-gallery exit also appears on #82 (3495639).

## Art defects

1. Jimmy's sign: fixed (James asked). The apostrophe was a 2x4 px tick against the S; it is now
   comma-shaped and centred. Recipe `docs/pt08/art/paint.cjs`; only those pixels of `pizzeria.png` changed.
2. Sergio's room, right wall by the bed: a hard-edged lighter patch starting about x 612, y 128.

## Antigravity retest

Use 1d7ed9d or the build above (run C). Retest the map (08-08), then 08-09 on the Mac: title,
New Game, save, Continue, controller, clean shutdown. 08-01 to 08-07 still need real-display and
controller eyes.

## Recommendation to James

Hold the merge until the Mac checks above and Antigravity's pass are done. Nothing found so far
blocks it.
