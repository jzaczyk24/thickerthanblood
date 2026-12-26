# 0045: Street people move on between passes, off screen

## Status

Accepted (Playtest 06, 2026-12-26). Uses the ambient flags of 0019.

## Context

James asked for a busier Whitestone where a street has changed a little on the way back. People
standing in fixed spots don't do that, and people changing in view look like a glitch.

## Decision

- `StreetLoop` gives a person a short list of stages. Which stage they are in is a story flag,
  `amb_loop_<id>`, so it is saved like any other ambient flag.
- A stage changes only while everything it touches is off screen.
- A pass counts only if the person was there to be seen. An empty spot never uses up a stage.
- A fight, a shop visit or Continue brings back the stage the player last saw.
- Several spots may share an id. They are one person, who is never in two places.
- Loops never carry a quest, reward or marker.

## Consequences

- Anything that needs exact timing or story weight belongs in a side story, not a loop.
- Each new loop adds one flag to the save.
- `tests/unit/test_busy_streets.gd` holds the rules; `tests/smoke/street_route.gd` reports any
  change that happened in view.
