# Playtest 02: low HP before Pinche Gato

**Finding:** no corruption. The first unexpected number is at New Game: Sergio starts
at **60/100** (`GameStateNode.STARTING_HEALTH`, the milestone 0.1 pizzeria-loop
placeholder, `docs/MILESTONE_0_1.md`, asserted by `tests/unit/test_stats.gd`). Nothing in
the prologue heals, so he reaches Whitestone and the fight at 60. Nothing afterwards
changes it: no double application, clamping or area-change loss, and Continue restores
it exactly. No equipment changes max HP, and no status effect outlives a battle.

**Item experiments:** Turbolixr (pizzeria stock) is designed to trade 15 HP for 40 SP
(`cost_health = 15`, never below 1 HP). Drinking it takes 60 to 45. Food only heals.

## Trace (HP and SP, max 100 / 30, no gear worn)

| Checkpoint | Clean | Damaged save | Turbolixr used (SP was 0) |
|---|---|---|---|
| New Game | 60, 30 | 60, 30 | 60, 30 |
| After profile setup | 60, 30 | 30, 30 | 45, 30 |
| Whitestone arrival | 60, 30 | 30, 30 | 45, 30 |
| Before and after a shop | 60, 30 | 30, 30 | 45, 30 |
| Before combat, battle entry | 60, 30 | 30, 30 | 45, 30 |
| After battle (seed 3) | 18, 30 | lost (game over) | 3, 30 |
| After Mrs. Russo's lunch | 100, 30 | not reached | 100, 30 |
| After Continue | 100, 30 | not reached | 100, 30 |

The trace used in-memory save data only; no save file was read or written.

## Fight outcomes by starting HP (400 seeds, attack only, no items or Guard)

| Start HP | Wins | Average HP left on a win |
|---|---|---|
| 100 | 400 | 56 |
| 60 | 398 | 16 |
| 45 | 203 | 5 |
| 30 | 4 | 4 |

A player who uses Guard, abilities or food does better than these.

## Seeing and recovering

HP is shown only in the pause/item menu; there is no on-street HUD or low-HP warning
before the fight. Food from the shops heals (slice 30, sandwich 40, chips 10, candy 8).

## Open decision for James

Nothing was changed. Options: start New Game at full HP (retires the pizzeria-loop
placeholder; 60 to 100 makes the fight noticeably easier), keep 60, or keep 60 and show
HP before the fight.

**Decision (James, 2026-12-22):** a new game now starts at full HP. Existing saves keep
their saved HP. The trace above describes the game before this change.
