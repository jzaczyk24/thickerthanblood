# 0043. The reusable side-story pieces

Status: Accepted (James, 2026-12-25). Optional objectives and meals restoring HP and SP are approved. Builds on ADRs 0019, 0026 and 0031.

## Decision

A side story is data: `QuestData` in `data/quests/`, a dialogue script, and nodes placed on a
map. No per-story code is needed for the usual shapes.

| Need | How |
|---|---|
| Prerequisites | `requires_flags`, `requires_quests`, `requires` (conditions, ADR 0042) |
| Discovery by walking there | a `StageZone` node; `QuestMarker` for the "!" |
| Stages | `~ set quest_<id> = n`, branches `[if quest_<id> = n]` |
| Key items | `~ do check_item_<id>`, `give_item_<id>`, `take_item_<id>` |
| A fight | `~ do fight_<encounter>`; branch on `encounter_<id>_won` |
| Optional objectives | `QuestOptional` entries, paid with the reward when their flag is set |
| A meal to finish | `~ do meal` restores everyone's HP and SP |
| Rewards, achievements | `reward_money`, `reward_items`, `achievement`, `~ do quest_done_<id>` |
| Saving mid-way | nothing to do: all of it is story flags and the bag |

Development test stories live in `data/dev/substories/` with scripts in `data/dialogue/dev/`.
The game never reads them: only `Quests.include_dir` in a debug build does.

Pinche Gato's scripts are unchanged. Its own events (`pinche_gato_fight`,
`pinche_gato_lunch`, the walk-ons) keep working; its meow is now a `StageZone`.
