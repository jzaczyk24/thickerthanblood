# ADR 0047: A development build with isolated slices

Status: Proposed (FL01, James's brief of 2026-12-28).

## Context

Playtesting a new neighborhood should not require playing up to it, and doing so must never
touch a real save or ship in a release.

## Decision

- `DevBuild.enabled()` is true with the custom export feature `ttb_dev` (the "macOS Dev"
  preset) or in the editor. Only that and the few switches normal code reads live in
  `src/core/dev_build.gd`.
- The slice selector and pause utilities live in `src/dev/` and `data/dev/`, are loaded by
  path only, and the production preset excludes both folders.
- Every slice saves to `user://dev/slice_<id>.json`. `DevBuild.leave()` (the title screen
  calls it) restores the player's own save path. Starting a slice resets `GameState` and the
  other runtime switches, and deletes that slice's old save.
- Combat Sandbox and the Gantry lab reuse the existing labs and keep no save.

## Consequences

The older "DEV:" rows on the title screen are replaced by one "Development Slices" row.
A debug export without `ttb_dev` no longer shows it (the F2 tools menu is unchanged).
