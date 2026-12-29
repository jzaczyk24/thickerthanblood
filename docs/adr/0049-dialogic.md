# 0049: Dialogic for new conversations, James's scripts kept as they are

Status: Accepted (2026-12-29). Builds on 0003.

## Context
James asked for "Dialogic 4" to be integrated. There is no Dialogic 4; this is
Dialogic 2.0 Alpha 20 (the newest tagged release, Godot 4.5+, MIT). Earlier
(2026-12-16) James chose plain-text scripts with our own parser.

## Decision
- The addon is vendored unmodified in `addons/dialogic/`, with its license.
- A conversation is a `.txt` script (unchanged) or a Dialogic timeline (`.dtl`).
  Anything that takes a `dialogue_path` accepts either; `DialogueBox` sends a
  `.dtl` to Dialogic. No existing line has been converted or edited.
- Timelines are drawn by our own Dialogic style (`src/dialogue/dialogic/`),
  matching the box, not by Dialogic's full-screen default layouts.
- Flags stay in `GameState`, never in Dialogic variables, so saves hold them.

## Consequences
- Two formats until James decides whether to move the existing scripts over.
- Dialogic is an alpha with its own autoload; update it by replacing the folder
  from a tagged release and running `test_dialogic.gd`.
- Not carried over to timelines yet: portraits for townspeople (party only),
  the left/right portrait flip, and boxes moved to the top of the screen.
