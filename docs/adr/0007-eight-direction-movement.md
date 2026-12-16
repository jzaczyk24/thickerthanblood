# 0007: Snapped 8-direction movement at constant speed

Status: Accepted (2026-12-16)

## Context
The brief asks for eight-direction movement with keyboard and controller. Raw analog
input would allow any angle and variable speed; raw keyboard diagonals would be 41%
faster than cardinals.

## Decision
- All input passes through `Input.get_vector()` and is snapped to the nearest of 8 unit
  directions (`Direction8.snap`). Speed is `move_speed` on every heading.
- Analog input past the 0.25 deadzone moves at full speed, like a d-pad. No
  acceleration: movement starts and stops instantly, as in classic 16-bit JRPGs.
- `facing` keeps the last non-zero direction for animation and interaction.
- Collision is a 10 px radius circle at the feet, `CharacterBody2D` in floating mode with
  `move_and_slide()`.

## Consequences
- Precise analog walking isn't possible. If playtesting wants walk/run, add a `run`
  action or a stick-magnitude threshold rather than free analog speed.
- Movement is not grid-locked. If design wants tile-step movement, that's a different
  controller and should be decided early.
