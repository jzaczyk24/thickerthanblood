# Aseprite: pixel art

Aseprite is where pixel art is authored and finished. Shared rules: `README.md` in this
folder. Decision: ADR 0034.

## Where things live

| Path | What | Edit by hand |
|---|---|---|
| `source/art/<category>/<name>/<asset>.aseprite` | The editable art | Yes, in Aseprite |
| `source/art/.../<asset>.sprite.json` | What the export must contain | Yes |
| `assets/sprites/<category>/<name>/<asset>.png` `.json` `.lock.json` `.frames.tres` | Exports | Never |

Older art in `assets/characters/` and elsewhere stays where it is until James approves a
swap. Its `.aseprite` copy under `source/art/` is made from it without changing a pixel.

## Commands

```sh
tools/ttb.sh aseprite create     # needs Aseprite: make a missing .aseprite from "import_sheet"
tools/ttb.sh aseprite export     # needs Aseprite: sheet, frame data and lock file
tools/ttb.sh import              # let Godot import new sheets
tools/ttb.sh aseprite frames     # SpriteFrames and palette variants
tools/ttb.sh aseprite validate   # no Aseprite needed; part of tools/ttb.sh check
```

Each takes an optional word to limit it, such as `export sergio`. Set `ASEPRITE` if the
program is not in `/Applications` or the Steam library. CI has no Aseprite, so exports are
committed. The lock file records a hash of the source and of the sheet, and `validate` fails
if a source changed without a new export or a sheet was edited by hand. `create` never
replaces an existing `.aseprite` unless given `--force`.

## Conventions

| Item | Rule |
|---|---|
| Map characters and NPCs | 48 x 64 cells, anchor (24, 64): feet on the bottom row, centred. Sprite offset (0, -32). The game draws them at 1.25x (ADR 0028), so draw at 1x |
| Directions | `e se s sw w nw n ne`, in that row order |
| Map animations | tags `idle_<dir>` (1 frame) and `walk_<dir>` (4 frames) |
| Walk order | contact, passing, other contact, other passing. Passing frames stand 1 px taller |
| Timing | frame duration in Aseprite: walk 125 ms (8 fps), idle 200 ms. Uneven durations are kept |
| Combat | tags `combat_idle`, `attack`, `hurt`, `guard`, `ko`, `skill_<name>`; list them in `required_tags` |
| Held poses | tag `pose_<name>`, drawn facing east |
| Color | RGB, hard-edged: alpha 0 or 255 only (`allow_soft_alpha` for effects) |
| Palette swaps | `recolors` in the spec: `{"crew_red": {"#2b7784": "#842b2b"}}` writes `<asset>_crew_red.png` |
| Outfits | one layer or group per outfit. A spec per outfit, same source, with `ignore_layers` |
| Names | lower_snake_case; asset names carry the character, e.g. `sergio_overworld` |
| Brands | fictional only |

## Spec file

```json
{"source": "sergio_overworld.aseprite", "export": "characters/sergio/sergio_overworld",
 "kind": "character8", "cell": [48, 64], "anchor": [24, 64], "columns": 5,
 "idle_frames": 1, "walk_frames": 4}
```

`kind: character8` requires the sixteen map animations and feet on the anchor row. Other
assets (tiles, props, vehicles, combat) use any other kind, list their animations in
`required_tags` (`{"attack": 3}`; 0 means any length), and set `grounded` to check feet.
Static tiles and props with no animation need no tags. Vehicles use `idle_<dir>` tags for
the directions they are drawn in.

## Contributing art (ChatGPT, Claude, anyone)

Deliver either a `.aseprite` file that follows the table above, or a PNG sheet on the same
grid (for a character, 5 columns by 8 rows: idle then walk) plus its spec with
`import_sheet`. Do not scale, smooth or anti-alias. Never change James's approved art:
propose a new file beside it, with a comparison, and wait for approval.

## Sergio walk proof of concept

`sergio_overworld` is today's sheet, unchanged. `sergio_overworld_proposed` is a proposal,
not used by the game. Comparison: `docs/images/sergio_walk_comparison.gif` (animated) and
`docs/images/sergio_walk_frames.png` (left to right: now, first proposal, current proposal).

Found in the current walk:

- On the diagonals the arms flare out and back, so Sergio's width swings between 33 and
  41 px, and the head drifts sideways by up to 2 px between frames.
- North and south shown in game are the derived frames James approved; east and west are
  steady. None of these change in the proposal.

The proposal holds one head and torso through each diagonal cycle, draws the elbows in,
swings the forearms by turns and keeps the legs as drawn
(`tools/aseprite/make_sergio_walk_proposal.gd`). James asked for this: something between
today's swagger and a first, stiffer proposal.

Still open, and needing painted frames rather than a script:

- Each diagonal has only one wide stride, so the two steps look alike.
- The idle drawings are shaded and posed differently from the walk, so Sergio changes a
  little when he stops.
