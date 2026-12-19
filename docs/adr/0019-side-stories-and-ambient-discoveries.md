# 0019: Tracked side stories are QuestData over one flag; ambient discoveries are only flags

## Status

Accepted (Milestone 0.2, James's request of 2026-12-19: "Distinguish ambient discoveries from
tracked side quests. Do not give every joke an objective marker or achievement.").

## Context

QUEENS_DEEP_CUTS.md asks for neighborhood scenes played "at walking speed" and says to keep
incidental moments off the checklist. Some entries are errands with steps and a payoff (the
communion money, the lawn chair summit, the barber's story that ends with Sunday Best). Others are
a joke or a regular you get to know (the Q14, Wrong Whitestone, the 2002 street hockey callback).
There was no quest system yet.

## Decision

- **Tracked side story** = a `QuestData` resource (src/quests/quest_data.gd) in data/quests/,
  written by `tools/build_whitestone_data.gd`. Progress is one integer story flag,
  `quest_<id>` (0 not started, 1.. the objective shown), plus `quest_<id>_done`. James's dialogue
  files move it with `~ set quest_<id> = 2` and finish it with `~ do quest_done_<id>`.
  `Quests` (src/quests/quests.gd) reads the flags, hands over rewards once (money, items, story
  flags, a progression event for bond points), and lists the log. Side stories appear in the item
  menu's "Side stories" row and their NPCs carry a `QuestMarker` ("!") only at the stages that
  involve them.
- **Quest money** stays in the quest: `QuestData.fund_cents` lives in the flag `quest_<id>_fund`,
  never in `GameState.money` or the inventory, so it can't be spent in shops or counted as resale
  goods (the communion envelopes).
- **Ambient discovery** = dialogue and flags only (`amb_*`, `seen_*`). No QuestData, no marker,
  no log entry, no achievement. Overheard talk (`AmbientChatter`) uses speech bubbles that never
  open the dialogue box or stop the player.
- **World events**: `~ do <event>` in neighborhood dialogue goes to `WorldEvents.handle`
  (src/world/neighborhood/world_events.gd) for anything that needs code: checking for three
  coffees, handing over the package, a mechanic's lesson. It sets flags the next dialogue line can
  read, and returns lines the NPC says as narration afterwards. `WorldEvents.CODE_FLAGS` lists the
  flags only code sets, so the dialogue test still catches typos.
- **Persistent world state** = `FlagGate` on any node: shown or hidden by story flags, either live
  or decided when the area loads (someone who leaves mid-visit is gone next time).
- **Once per visit** = `NeighborhoodLevel.visit_flags`, cleared when the area loads.

## Consequences

- Side stories are data plus James's dialogue; adding one needs no new code unless it needs a new
  world event.
- The dialogue runner now treats an unset flag compared with a number as false instead of an
  error.
- A real calendar (the Q14's "one Saturday") and saving the quest log are later work; both are
  story flags already, so saves carry them.
