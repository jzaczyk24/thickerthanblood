# Production pipeline

The single entry point for making things that go into the game. This page owns the shared
rules; each tool has its own page.

## Tools and canonical sources

| Tool | Owns | Editable source | Generated output | Page |
|---|---|---|---|---|
| Aseprite | Pixel art | `source/art/` | `assets/` | `aseprite.md` |
| QGIS | Geographic reference | `source/geo/` | `tools/data/geo/` | `qgis.md` |
| LDtk | Map screen ground; layout of new neighborhoods (ADR 0036) | `source/levels/` | `data/neighborhoods/whitestone_map.png` | `ldtk.md` |
| Logic Pro | Music projects | `assets/music/v3/Logic/` | `assets/music/v3/OGG/` | `logic.md` |
| OBS Studio | Playtest evidence | `source/obs/` | recordings, never committed | `obs.md` |
| Godot 4.8 | Runtime, gameplay, presentation | `src/`, `data/` | builds in `build/` | `../ARCHITECTURE.md` |
| GitHub | Versions, docs, issues | the repository | | |

Sample-driven music follows the fictional source record standard in [music.md](music.md).

## Commands

```sh
tools/ttb.sh help      # everything available
tools/ttb.sh check     # validation, then the full test suite: run before committing
```

A tool adds commands as `tools/<area>/<cmd>.sh`; `tools/<area>/validate.sh` runs as part of
`check`, so it must pass on a machine with none of the Mac tools installed.

| Task | Command |
|---|---|
| First import of a clone | `tools/ttb.sh import` |
| Some of the tests | `tools/ttb.sh test <file> [name]` |
| Soundtrack check | `tools/ttb.sh audio validate` |
| Playtest at a capture size | `tools/ttb.sh obs play [720]` |
| Mac build, ad-hoc signed (testing) | `tools/ttb.sh macos release --export-only` |
| Mac build, signed and notarized | `tools/ttb.sh macos release` |

Content data is still built by the Godot tool scripts in `tools/`, in the order their ADRs
give (`tools/build_whitestone_all.sh` for Whitestone).

## The Mac's tools (audited 2026-12-23)

| App | Version | Scriptable |
|---|---|---|
| Godot | 4.8 stable, export templates installed | yes, headless |
| Aseprite (Steam build) | 1.3.18.7 | yes, `--batch` |
| QGIS | 3.44.16 | `qgis_process`, with `PROJ_DATA` set to the app's `Contents/Resources/qgis/proj` |
| LDtk | 1.5.3 | no command line |
| OBS Studio | 33.0.3 | launch flags only; setup is in its window |
| Logic Pro | 13.0.1 | no |

Git LFS is not installed and not used: nothing is large enough to need it. Adopting it
later, above all rewriting history into it, needs James's approval.

Map data needs attribution wherever it is shown: © OpenStreetMap contributors (ODbL), US
Census TIGER 2002, NYC PLUTO.

Licences: none of these applications or their content libraries may be committed. Each tool
page covers what its licence means for the files we do commit.

## Who does what

| Contributor | Role |
|---|---|
| James | Director. Final say on every creative decision, asset approval, merges, releases |
| Claude | Architecture and implementation |
| ChatGPT | Creative development, asset production, design, independent review |
| Supplemental agents | Bounded implementation and QA tasks from a written brief |

**Needs James's approval:** creative direction (including any change to how a character
looks or a track sounds), replacing an approved asset, migrating a production map or the
repository's history, a paid dependency, a licensing risk, publishing anything outside the
repository, and merging.

## Handing in an asset

1. Put the editable source in its folder above, named in `snake_case`.
2. Export with the tool's command, or the manual steps on its page.
3. Run `tools/ttb.sh check`.
4. Open a pull request with one workstream in it, and say what a person still has to look
   at, listen to or try on the Mac.

## Checked by a machine, or by a person

| Automated (`tools/ttb.sh check`) | Needs a person, the Mac or a controller |
|---|---|
| Game tests, including saves, quests and input bindings | A fresh Mac build opens and plays |
| Each tool's file validation | A physical controller: movement, menus, the Back button |
| Generated files match their generators | Art and animation look right; music and loop seams sound right |
| Approved audio is unchanged | OBS records what the profile says |

## Rules

- Edit sources, never generated files. A generated file is rebuilt by its script, and the
  same inputs give the same bytes.
- Never overwrite James's art or music. An export that would replace an approved asset
  writes elsewhere until James approves the swap.
- The repository is public. Never commit application binaries, sample libraries,
  sound-library content, restricted geographic data, recordings or anything personal.
- Where CI can't reproduce an output (Aseprite, Logic, licensed data), say so on the tool's
  page and give the manual export and check steps.
