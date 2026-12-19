# 0020: Optional challenges are ChallengeData over story flags; mastery is won in a bout

## Status

Accepted (Milestone 0.2, James's request of 2026-12-19: "Implement the optional combat
encounters, training challenges and personal weapon acquisition sequences documented in
COMBAT_DESIGN.md and QUEENS_DEEP_CUTS.md ... Ensure every reward can be acquired through normal
gameplay without development controls.").

## Context

COMBAT_DESIGN.md names fights with rules attached: the retired boxer's exhibition ("solo
exhibition with bare hands, no items and no backup ... one of the hardest optional fights in
Queens"), the underground wrestling champion (Fold the World), and teachers whose lessons finish a
neighborhood discipline (His Father's Hands needs all six, The Sunday Gravy needs the restaurant
owner's). Until now a lesson was one talk, so a discipline could be finished without ever fighting,
and an `EncounterData` had no rules, no record and no rematch. Losing any fight was game over.

## Decision

- **ChallengeData** (src/challenges/challenge_data.gd, data/challenges/, written by
  tools/build_challenges_data.gd) wraps an encounter with rules (`bare_hands`, `required_family`,
  `min_items_used`, `min_counters`), unlock requirements (trees with lessons done or mastered,
  earlier challenges, story flags), first-win rewards (training steps, items, money, flags, a
  progression event, verbatim `win_lines`) and rematch pay.
- **The record is story flags**: `challenge_<id>_wins`, `_losses`, `_done` (the first win that met
  the rules; rewards are paid inside that guard, once). `Challenges` (src/challenges/challenges.gd)
  reads them, says why a challenge is locked or why Sergio isn't ready, starts the fight and
  records the result from `GameState.finish_encounter`. Its result lines play when the level
  loads (`NeighborhoodLevel`).
- **Rules the fight knows** are tallied by `Battle` (`items_used`, `counters_landed`) and handed
  over in `GameState.last_battle`. Weapon rules are checked before the fight starts. A won fight
  that broke a rule still counts as a win in the record but pays nothing and leaves the challenge
  open.
- **Encounter flags**: `friendly` (losing puts Sergio back where he stood at 1 HP, not game
  over), `solo` (no allies), `no_items` (the Item command is off).
- **Mastery is won in a bout.** A teacher gives one lesson a visit (`~ do lesson_<tree>`, flag
  `lesson_today_<tree>`, cleared on every neighborhood level load) up to the tree's last step. The
  last step is that neighborhood's mastery bout (`<tree>_mastery`). The Whitestone mechanic's
  third lesson became his bout.
- **Dialogue starts a challenge** with `~ do challenge_<id>`: `WorldEvents` either queues it
  (`Challenges.requested`, started by the `Npc` once the talk closes) or says why not.
- **The boxer is hard by thinking, not HP**: top intelligence tier, the boxer job, innate counter
  and evasion points (`CharacterData.innate_points`), and the `reads_patterns` trait: repeating a
  move on him adds `Battle.PATTERN_COUNTER_BONUS` to his counter chance.
- **Personal weapon stories are QuestData** (ADR 0019) with small code events in `QuestEvents`
  and two helpers: `BoxHaul` (carry boxes to a truck) and `JamaicaStorefront` (the next visit is
  "the next morning").
- **Venues** are stand-in rooms in src/levels/queens/ (tools/build_queens_venues.gd), reached by
  the brothers' car on 14th Avenue until the real neighborhoods exist.

## Consequences

- Every reward is reachable without DevUnlocks; test_challenges.gd follows each one from an NPC
  in a reachable scene.
- Story gates the main plot will own (the warehouse story and funeral for The Walking Stick,
  Tina's and Sergio's personal stories) are PLACEHOLDER steps today. When those stories exist,
  add their flags to the quest dialogue or to `ChallengeData.requires_flags`.
- Adding a challenge is data plus one `~ do challenge_<id>` line in someone's dialogue.
