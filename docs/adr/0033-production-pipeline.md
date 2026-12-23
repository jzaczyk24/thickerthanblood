# ADR 0033: Production sources, one entry point and file-based validation

Status: Accepted (2026-12-23)

## Context

Aseprite, QGIS, LDtk, OBS and Logic Pro joined Godot (James, production toolchain sprint).
Several contributors and agents use them. The Mac apps don't exist in CI or cloud sessions,
and the repository is public.

## Decision

- Editable sources live in `source/<area>/`, which Godot ignores. Existing Logic projects
  stay with the soundtrack in `assets/music/v3/Logic/` rather than being moved.
- `tools/ttb.sh` is the only entry point. It finds `tools/<area>/<cmd>.sh` itself, so adding
  a tool doesn't edit a shared file. It is a shell script, like the existing build scripts,
  not a new framework.
- Each area validates its committed files without its app (`tools/<area>/validate.sh`), so
  one command checks everything anywhere.
- Approved audio is pinned by hash; a change needs an explicit re-pin in the same diff.
- No Git LFS yet, and no new runtime or addon dependency.

## Consequences

Exports that need a Mac app are run by hand or by a session on the Mac, and CI checks only
their results. Whether LDtk authors levels is decided separately and is James's call.
