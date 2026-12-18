# Milestone 0.2: combat foundation

James, 2026-12-18. `docs/COMBAT_DESIGN.md` is the design authority. Everything in 0.1
keeps working. Build for four active party members from day one, even while only Sergio
and Alex are playable. The architecture must allow out-of-turn reactions, consecutive
enemy actions, turn manipulation and multi-phase bosses without a rewrite.

| Step | Work | Status |
|---|---|---|
| 1 | Dynamic SPD-based turn order with eight visible upcoming actions | Done (ADR 0010) |
| 2 | Action recovery costs and turn-order previews | |
| 3 | Shared commands for Sergio and Alex | |
| 4 | Buffs, debuffs, status effects and their durations | |
| 5 | Party targeting, interception, incapacitation and revival | |
| 6 | Character-specific signature mechanic support | |
| 7 | Individual movesets and ultimates, in later passes | |

## Step 1 notes
- `src/combat/turn_timeline.gd`: the queue. `Battle` (party of up to four) uses it; the
  combat screen shows the next eight actions along the top, the acting one framed.
- Tests: `tests/unit/test_turn_timeline.gd` (including "preview and actual order agree"
  from the playtest checklist), plus party and streak cases in `test_battle.gd`.
