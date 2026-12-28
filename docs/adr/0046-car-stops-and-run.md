# 0046. Curb stops for Alex's car, and an overworld run

Status: Proposed
Date: 2026-12-28

## Context

James's Whitestone 09 pass asks for a way to get across Whitestone: a remappable run, and a
controller friendly car menu that reaches every accessible block. The car was two hand-placed
nodes on 14th Avenue.

## Decision

- `CarStops` holds one curb stop for each of the 16 Whitestone blocks as data in code, and builds
  the car, its spawn and `CarMenu` at runtime on the block where it is parked
  (`whitestone_car_stop` flag). Old saves fall back to `whitestone_car_parked_east`.
- Story gates are unchanged: the car appears and drives only when it did before.
- Running is a level property (`Player.can_run`), set on Whitestone streets and the 1990 street
  outside the hockey shift and the hand truck. Settings (hold or toggle, button, key) live in
  `user://settings.cfg`, not in the save.

## Consequences

- A new block needs one entry in `CarStops` with a spawn that is clear of walls and props
  (`test_car_stops.gd` checks every entry).
- The 1.6 multiplier is a starting value for playtesting.
