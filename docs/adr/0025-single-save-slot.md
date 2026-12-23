# 0025: One save slot, written as typed JSON from the live game state

## Status

Accepted for Milestone 0.1 (task 20, task 21). Open to review.

## Context

0.1 needs save, quit and resume (one slot). Almost all progress already lives in
`GameState`: story flags, quests, relationships, training and looted sources are all flags;
the rest is money, the party (health, stamina, gear), the bag and where the player stands.

## Decision

- **`SaveGame`** (src/core/save_game.gd) turns the live `GameStateNode` into plain data
  (`snapshot`), puts it back (`restore`), and reads and writes `user://save.json`.
- **JSON with typed flags.** Each flag is stored as `[name, type, value]` so an int stays an
  int through JSON. Items and gear are saved by id and found again through `ItemCatalog` and
  `EquipmentCatalog`. Gear uses `Party.save_equipment`, which already existed.
- **Where you stand** reuses the "back from a fight" mechanism in `Level._ready`: restoring
  sets `GameState.return_position`, `return_facing` and `has_return_point`, then changes to the
  saved level.
- **Bad files never crash.** A missing file, a parse error, a wrong `version`, a missing
  section or a level that no longer exists all read as "no save". Unknown item ids are
  skipped. `restore` checks everything before it touches the state. Writes go to a temp file
  and are renamed into place.
- **Saving** is a row in the item menu (the stand-in pause menu), refused during a fight.
  **Continue** is the first title row only when a save exists, so the release menu is unchanged
  without one.
- **Not saved:** a fight in progress (saving is only offered while walking).

## Consequences

- Bump `SaveGame.VERSION` when the format changes; an older save then reads as no save
  until a migration is written.
- New game state that isn't a flag, money, party, bag or location must be added to
  `snapshot` and `restore`, with a round-trip test.
