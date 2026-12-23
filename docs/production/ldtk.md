# LDtk (evaluation only)

LDtk is a **candidate** level editor. No production map has moved to it, and none moves
without James's approval. Recommendation and reasons: [ADR 0036](../adr/0036-ldtk-evaluation.md).

## What is here

| Path | What |
|---|---|
| `source/levels/whitestone.ldtk` + `whitestone/*.ldtkl` | Proof of concept: the 8 Whitestone street maps, one level file each, placed as in the street table |
| `tools/ldtk/` | Converters (Python standard library, no add-on, no LDtk needed) |

It is a copy. The game still builds from `tools/data/*_blockout.json`, and changes to the
LDtk files have no effect on the game. `source/` is ignored by Godot and never exported.

## Commands

```sh
tools/ttb.sh ldtk validate   # exact round trip; needs python3 only
tools/ttb.sh ldtk import     # LDtk -> build/ldtk/blockouts (never tools/data)
tools/ttb.sh ldtk preview    # build Whitestone from LDtk in a scratch copy, list what differs
tools/ttb.sh ldtk seed       # blockouts -> new LDtk project (--force discards LDtk edits)
```

## Layers

| Layer | Edits |
|---|---|
| Ground | Streets, sidewalks, kerbs, crossings (IntGrid; values are only ever appended) |
| Solids | Collision tiles, from `street_tiles.png` |
| Footprints | Which building each solid cell belongs to |
| Barriers | Street-closed barricades at the map edge (a solid tile must be under each) |
| Markers | `Spot` (doors, NPCs, props the builders place by name), `Building`, `Prop`, `Label`, `PlayerSpawn` |
| Reference | Seams, shops, bus stops and story spots from the street table. Look only; never imported |

## Rules

- LDtk 1.5.3. Leave LDtk's own backups off; Git is the backup.
- One person edits a level at a time. Two new entities in the same level, or two ground
  edits on the same line of the file, conflict in Git.
- What LDtk shows is the placeholder collision tiles, not the game's art, which
  `tools/build_street_art.gd` draws from the blockout.
- Seams come from the street table, not from LDtk.
- Map data traced from OpenStreetMap is (c) OpenStreetMap contributors, ODbL.

## Checked by hand (2026-12-23)

LDtk 1.5.3 (Linux build) opened the project, drew all 8 levels and saved it; a second save
changed nothing. Not checked: the macOS app, and editing by mouse. To try it, open
`source/levels/whitestone.ldtk` in LDtk on the Mac.
