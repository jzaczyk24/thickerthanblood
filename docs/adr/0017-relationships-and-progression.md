# 0017: Relationship and character progression live in story flags, read through Progression

## Status

Accepted (Milestone 0.2, James's request of 2026-12-19).

## Context

COMBAT_DESIGN.md ("What the player learns over dinner", "Relationships", the four kits) and the
story bible describe six pairwise bonds built through meals, conversations, shared fights and side
stories, character-specific rewards, Sergio's teachers and neighborhood trees, six pair attacks
and the four-person Thicker Than Blood. Progress must be persistent and grantable by future quests
without touching individual scenes.

## Decision

- All progress is story flags (`bond_points_<bond>`, `bond_rank_<bond>`, `training_<tree>`,
  `event_<id>`, `reward_<id>`), so it persists with the flags and any quest condition can read it.
- `Progression` (src/progression/progression.gd) reads and writes through two callables:
  GameState's flags in play, a Dictionary in tests. Combat code never names the autoload.
- Data: `BondData` (six arcs, rank thresholds, `RewardData` list), `TrainingData` (six
  neighborhood trees with teachers), `ProgressionEventData` (reusable meals, favors, side stories,
  lessons, crew dinner). Quests fire events by id (`GameState.progression_event`). Winning a fight
  gives every present pair a little (shared fights).
- Rewards: flags and items are granted when earned; everything else is read at fight start by
  `Progression.prepare_kit`, which returns a per-fight copy of the kit (Tina's charges and
  Stabilize, Darius's Heat and openings, Alex's network, call strength, Influence and Everybody Eats,
  Sergio's style ranks and completed neighborhoods). Sergio's teachers add skills to his Combatant
  for the fight. Darius's wholesale discount and stock apply in shops.
- Pair attacks (src/combat/duos.gd): unlocked at arc rank 2. They spend the initiator's turn,
  delay the partner by 35, need both able to act, once per pair per fight; the Team command
  previews both costs. Thicker Than Blood: all six arcs complete, all four conscious with
  ultimates ready, empties all four meters; Alex calls backup, Tina prepares the crew, Darius opens,
  Sergio finishes; full party recovery and very heavy damage.
- Relationship menu (src/ui/relationship_menu.gd) from the item menu's last row: arcs, ranks,
  points, every reward earned or pending, pair attacks, training trees, Thicker Than Blood.
- Developer controls (DevUnlocks + combat lab rows): set any arc rank or tree, complete or clear
  everything, fire any progression event, and use the saved game's progress in lab fights.

## Consequences

- Thresholds, which rank grants what, reward numbers and texts are PLACEHOLDER for James. Alex's
  "basic favor" is read as Family Business and Darius's counters as You Missed (flagged).
- Not built: layered musical motifs for Thicker Than Blood (no stems), boss phase boundaries,
  relationship-based Panic recovery, real meal and side-story scenes (they fire the events).
