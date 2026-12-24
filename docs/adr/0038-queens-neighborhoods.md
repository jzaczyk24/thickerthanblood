# 0038. The neighborhoods outside Whitestone are built from street tables

Status: Proposed

Supersedes the graybox shells of ADR 0032. Changes where the venue doors of
ADR 0020 lead.

## Context

James asked for all six areas to be built ("let's get 'em all built") and to
use their placement guide (`docs/levels/QUEENS_PLACEMENT.md`) and storefront
kit (`docs/levels/QUEENS_KIT.md`). There is no exploration art for these areas
beyond the sixteen street scenes, and no story, people or shop data for them.

## Decision

- `tools/data/queens/<id>.json` holds each area's streets (ADR 0032's real
  points) and its buildings. `tools/build_queens_streets.gd` writes
  `src/levels/queens/streets/<id>.tscn` and `data/neighborhoods/<id>.tres`.
- Ground, roads, crosswalks and unnamed buildings are drawn in code
  (`QueensGround`) as placeholders, one palette per area.
- The kit's art faces south, so it stands on the north side of an avenue, or
  in a paved pocket off a north-south street. The kit's files are not changed.
- Places named in `docs/DINING_DESIGN.md` get a plain signed front and a map
  entry. They sell nothing until James sets prices and effects. Proposed
  establishments are left out.
- The brothers' car drives from 14th Avenue to each area and stops at the
  guide's starting point. Five venue interiors are entered from their street
  and let out there. The EMS station and the underground card are still driven
  into directly. Malba has its own drive choice.
- Debug builds keep a picker on the title screen's map button to jump to an
  area.

## Simplifications

- Streets are straight and square. Jackson Heights' Broadway is a short
  stair-stepped stub; other diagonals are squared up or left out.
- The DiStefano house has no 2002 interior. The door stays shut and the terrace
  is reached around the side.
- No encounters, buses, townspeople or side stories.
- Each area keeps its own scale (0.9 to 2.3 m a tile) from the walk times.

## Consequences

Named places appear on the neighborhood map. Real art replaces the drawn
ground and fronts piece by piece by editing the tables.
