# Milestone 0.2: combat foundation

James, 2026-12-18. `docs/COMBAT_DESIGN.md` is the design authority. Everything in 0.1
keeps working. Build for four active party members from day one, even while only Sergio
and Alex are playable. The architecture must allow out-of-turn reactions, consecutive
enemy actions, turn manipulation and multi-phase bosses without a rewrite.

| Step | Work | Status |
|---|---|---|
| 1 | Dynamic SPD-based turn order with eight visible upcoming actions | Done (ADR 0010) |
| 2 | Action recovery costs and turn-order previews | Done (ADR 0011) |
| 3 | Shared commands for all four party members | Done; Signature and Ultimate shown disabled |
| 4 | Buffs, debuffs, status effects and their durations | Done |
| 5 | Party targeting, interception, incapacitation and revival | Done |
| 6 | Character-specific signature mechanic support | Hooks only: `fatal_guards`, `reactions` |
| 7 | Individual movesets and ultimates, in later passes | |

## Step 1 notes
- `src/combat/turn_timeline.gd`: the queue. `Battle` (party of up to four) uses it; the
  combat screen shows the next eight actions along the top, the acting one framed.
- Tests: `tests/unit/test_turn_timeline.gd` (including "preview and actual order agree"
  from the playtest checklist), plus party and streak cases in `test_battle.gd`.

## Foundation pass (James, 2026-12-19)
James asked for steps 1-5 together plus seven stats, portraits in the queue and a
development combat lab, no kits. See ADR 0011.

- **Combat lab**: debug builds, title menu "DEV: COMBAT LAB" (`src/debug/combat_lab.tscn`).
  Tick party members, set enemy counts with left/right, toggle Escape, start. Each fight
  uses a fixed seed that goes up by one, so a fight can be replayed.
- **Data**: `tools/build_combat_lab_data.gd` writes Alex, Dee and Tina from the aptitude
  table and the PLACEHOLDER lab skills, statuses, enemies and revive item.
- **Tests**: `test_combat_rules.gd`, `test_turn_timeline.gd`, `test_combat_lab.gd`, and
  the party, preview and four-member cases in `test_battle.gd` and `test_combat_scene.gd`.
- Not yet: ghosts for delayed turns, enemy observation and morale, firearms, duo
  attacks, meters, bonus actions, multi-phase bosses (the timeline's remove/add already
  covers a phase handoff).
