# Production pipeline

The single entry point for making things that go into the game. This page owns the shared
rules; each tool has its own page.

## Tools and canonical sources

| Tool | Owns | Editable source | Generated output | Page |
|---|---|---|---|---|
| Aseprite | Pixel art | `source/art/` | `assets/` | `aseprite.md` |
| QGIS | Geographic reference | `source/geo/` | `tools/data/geo/` | `qgis.md` |
| LDtk (candidate only) | Level authoring evaluation | `source/levels/` | outside shipped builds | `ldtk.md` |
| Logic Pro | Music projects | `assets/music/v3/Logic/` | `assets/music/v3/OGG/` | `logic.md` |
| OBS Studio | Playtest evidence | `source/obs/` | recordings, never committed | `obs.md` |
| Godot 4.8 | Runtime, gameplay, presentation | `src/`, `data/` | builds in `build/` | `../ARCHITECTURE.md` |
| GitHub | Versions, docs, issues | the repository | | |

## Commands

```sh
tools/ttb.sh help      # everything available
tools/ttb.sh check     # validation, then the full test suite: run before committing
```

A tool adds commands as `tools/<area>/<cmd>.sh`; `tools/<area>/validate.sh` runs as part of
`check`.

## Rules

- Edit sources, never generated files. A generated file is rebuilt by its script, and the
  same inputs give the same bytes.
- Never overwrite James's art or music. An export that would replace an approved asset
  writes elsewhere until James approves the swap.
- The repository is public. Never commit application binaries, sample libraries,
  sound-library content, restricted geographic data, recordings or anything personal.
- Where CI can't reproduce an output (Aseprite, Logic, licensed data), say so on the tool's
  page and give the manual export and check steps.
