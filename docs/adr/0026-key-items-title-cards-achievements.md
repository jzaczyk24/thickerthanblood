# 0026: Key Items, dialogue title cards, achievements and after-fight dialogue

## Status

Accepted for Milestone 0.1 (task 19, Substory #01 Pinche Gato). Open to review.

## Context

The substory needs a bribe item that can't be sold or used, a title card that appears in the
middle of a conversation, an achievement, and lines that play after a fight.

## Decision

- **Key Items** reuse `ItemData.quest_item` (ADR 0019). `Inventory.get_key_items()` feeds a
  "Key Items (n)" category in the item menu; key items leave the main list. They are already
  unsellable, undiscardable and unusable.
- **Title cards**: `~ do title_card_<id>` in a script. `DialogueBox` handles it itself: it
  holds the `DialogueRunner` (`hold()`/`release()`), hides the box, plays `TitleCard`, then
  carries on with the next line. Lettering lives in `TitleCard.TEXTS`.
- **Sound**: `~ do sfx_<cue>` plays `assets/placeholder/sfx/<cue>.wav` through `Sfx`.
- **Achievements**: `AchievementData` resources in `data/achievements/`, unlocked once with
  `Achievements.unlock(id)`, stored as the flag `achievement_<id>` (so they save and load for
  free). `QuestData.achievement` unlocks one on completion; `AchievementToast` shows it.
- **Requested fights**: `~ do pinche_gato_fight` sets `WorldEvents.requested_fight`; the Npc
  starts it when the conversation closes. It is a plain encounter, not a Challenge.
  `EncounterData.after_dialogue` plays once, through the level, on the first win.
