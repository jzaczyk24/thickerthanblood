# Data schemas

Status: **proposal, none of this is implemented yet.** Field lists are a starting
point for review, not a game design. Stat names, slots and numbers are placeholders
until the design docs define them. No narrative content is implied.

## Format

Authored content is stored as Godot custom Resources (`extends Resource` with a
`class_name`), saved as text `.tres` files under `res://data/<type>/` (ADR 0003).

Why: typed fields with editor validation and inspector editing, references between
assets by file (a dialogue line can point at a speaker Resource), diffable text files,
no parser to maintain. If writers later need a spreadsheet or script-like workflow, an
importer can generate these Resources; the runtime still only sees Resources.

Common rules for every schema:

- `id: StringName`, snake_case, unique per type, stable once referenced.
- Player-facing text is in fields named `display_name`, `description` or `text`,
  separate from ids, so it can be moved to translation tables later.
- References to other content use typed Resource fields
  (`speaker: CharacterData`), not id strings, unless the reference must be stored in
  a save file, in which case it's the id.
- Resources are read-only at runtime. Mutable state (current HP, inventory counts,
  flags) lives in runtime objects or `GameState`, never written back into a `.tres`.

## Proposed types

### StatBlock (embedded in other Resources)

| Field | Type | Notes |
|---|---|---|
| `max_health` | `int` | HP |
| `max_stamina` | `int` | SP: spent by skills; restored by drinks, Attack (+5) and Guard (+10) |
| `attack` | `int` | STR |
| `defense` | `int` | VIT |
| `speed` | `int` | SPD: drives the turn queue (ADR 0010) |
| `technique` | `int` | TEC: accuracy, healing, status application (0.2) |
| `luck` | `int` | LCK: criticals, evasion, secondary effects (0.2) |

Derived stats are computed by static functions (`Stats.total(base, equipment)`) so
they can be unit tested without scenes.

### CharacterData — `data/characters/`

| Field | Type | Notes |
|---|---|---|
| `id` | `StringName` | |
| `display_name` | `String` | |
| `base_stats` | `StatBlock` | |
| `special` | `AbilityData` | the one special ability usable in combat, optional (built, task 15) |
| `special_chance` | `float` | enemies only: 0 to 1 chance to use `special` when affordable (built, task 15) |
| `growth` | `GrowthData` | what levels add, `data/progression/growth/` (built, ADR 0039); null for enemies |
| `portrait` | `Texture2D` | optional, for dialogue |
| `overworld_sprites` | `SpriteFrames` | optional |

### EquipmentData — `data/equipment/` (built, 0.2; ADR 0013)

Extends ItemData. Written by `tools/build_equipment_data.gd`.

| Field | Type | Notes |
|---|---|---|
| `kind` | `enum Kind` | `HEADGEAR`, `TOP`, `BOTTOM`, `FOOTWEAR`, `ACCESSORY`, `WEAPON`, `HOLSTER` |
| `family` | `enum Family` | weapons and holster pieces (`FIST`, `ONE_HANDED_BLUNT`, ..., `HANDGUN`, `TASER`) |
| `counts_as_unarmed` | `bool` | The Golden Gloves |
| `modifiers` | `StatBlock` | added while worn |
| `base_stat_percent` | `int` | Ettore's Watch: 10, applied to base stats first |
| `defense_bypass_percent` | `int` | The Golden Gloves: 30 |
| `passives` | `Array[PassiveData]` | effect + numbers; strongest duplicate applies |
| `allowed_characters` | `Array[StringName]` | character ids; empty = anyone |
| `unique`, `sellable`, `discardable`, `bulk_sellable`, `sell_value` | | heirlooms, 100% Genuine |
| `tags` | `Array[StringName]` | e.g. `premium_sneakers`; `mastery` = His Father's Hands (never carried) |
| `basic_power_percent`, `basic_recovery`, `basic_stagger_chance` | | weapon basic-attack overrides; -1 = the family's |
| `grants_skills` | `Array[AbilityData]` | BAH GAWD, Cuando Lleguemos a Casa, Put It on My Tab |
| `inscription` | `String` | Fold the World |
| `tracks_acquisition` | `bool` | sets `acquired_<id>` when the party gets it |

Weapons: `tools/build_weapons_data.gd` (run after the equipment tool) writes
`data/equipment/weapons/{ordinary,grails,personal}/` (the prototype's bat stays at
`data/equipment/aluminum_bat.tres`), `data/statuses/weapons/`, `data/abilities/weapons/`
and the families, `FamilyData` in `data/weapons/families/` (basic power, recovery and
stagger from the grades, guard percent, proficiency passives). See ADR 0014.

Characters have eight slots (`EquipmentData.Slot`): Headgear, Top, Bottom, Footwear,
Accessory 1, Accessory 2, Weapon, Holster. `CharacterData.refused_families` and
`favored_families` hold weapon preferences. `LoadoutData` (`data/loadouts/`) is a sample
loadout: a character id and slot -> piece.

### ItemData — `data/items/`

| Field | Type | Notes |
|---|---|---|
| `id` | `StringName` | |
| `display_name` | `String` | |
| `description` | `String` | |
| `restore_health` | `int` | 0 if none |
| `restore_stamina` | `int` | 0 if none |
| `cost_health` | `int` | HP lost after use, never below 1 HP (energy drinks) |
| `price` | `int` | default shop price |
| `usable_in_combat` | `bool` | |
| `is_drink` | `bool` | drinks say "drank"; by convention food restores HP and drinks SP (James, 2026-12-16) |
| `icon` | `Texture2D` | |

### ShopData — `data/shops/`

| Field | Type | Notes |
|---|---|---|
| `id` | `StringName` | |
| `display_name` | `String` | |
| `stock` | `Array[ItemData]` | unlimited stock in 0.1 |
| `price_overrides` | `Dictionary[StringName, int]` | item id → price, optional |

### AbilityData — `data/abilities/` (built, task 15)

| Field | Type | Notes |
|---|---|---|
| `id` | `StringName` | |
| `display_name` | `String` | |
| `description` | `String` | |
| `stamina_cost` | `int` | |
| `power_percent` | `int` | damage as a percentage of a basic attack |
| `target`, `weight` | enums | who it's aimed at; quick/standard/heavy recovery (70/100/140) |
| damage, support, queue, status groups | | see `src/combat/ability_data.gd` and ADR 0011 |

Damage: `attack * power / 100 - defense / 2`, at least 1 (defense reduced by
any bypass), then ±10% variance, once per move per target (cosmetic hits split
it). Then the user's kit percent, weakness ×1.25, critical ×1.5, exposed ×1.5,
staggered ×1.25, guarding ×0.5. Hit chance `100 + TEC/2 - target LCK` (50–100),
minus the target's evasion points (not below 25); critical chance `LCK/2 + bonus`
(max 50) plus crit points from statuses and kits.

### Kits — `data/kits/` (built, 0.2)

`SergioKitData` (styles as `StyleData`, ranks, neighborhoods, Made in Queens),
`AlexKitData` (contacts as `ContactData` in `data/kits/contacts/`, six equipped,
Influence rules, call lines, Everybody Eats), `DariusKitData` (Heat tiers, passives,
Everything Must Go), `TinaKitData` (charges, orders, passives, Golden Hour).
Attached to `CharacterData.kit`; written by `tools/build_kits_data.gd`. See ADR
0012. Kit skills are in `data/abilities/{sergio,alex,darius,tina}/`, kit statuses
in `data/statuses/kits/`.

`CallShot` in `data/kits/calls/<contact>.tres` is a call's staging (frames, anchors, timing),
generated from the art manifest by `tools/build_call_shots.gd`. See `docs/BACKUP_PLAYBACK.md`.

### StatusData — `data/statuses/` (built, 0.2)

Buffs, debuffs and conditions: percent modifiers per stat, `stun`,
`tick_percent` (damage over time, negative heals), `harmful`, `duration` in the
affected fighter's own turns.

### EncounterData — `data/encounters/` (built, task 17)

| Field | Type | Notes |
|---|---|---|
| `id` | `StringName` | also names the won flag `encounter_<id>_won` |
| `enemies` | `Array[CharacterData]` | enemies reuse CharacterData |
| `reward_money` | `int` | cents, paid on the first win only |
| `reward_items` | `Array[ItemData]` | given on the first win only |
| `requires_flag` | `StringName` | the map trigger appears only once this flag is set |
| `xp_reward` | `int` | to each fighter in full, on the first win only (`docs/LEVELING.md`) |

Fleeing isn't in 0.1. Placed on a map with an `EncounterTrigger` (a visible placeholder
enemy you walk into). After a win the player returns to where the fight started; after a
loss, game over and then the title (James, 2026-12-16).

### Dialogue — `data/dialogue/*.txt`

Plain-text scripts in James's format, not Resources (ADR 0003). The format is in
`docs/DIALOGUE_FORMAT.md`. `DialogueScript` parses a file into sections of steps (line,
choices, set, clear, do, jump), each with an optional flag condition.

### QuestData — `data/quests/` (substories)

| Field | Type | Notes |
|---|---|---|
| `id` | `StringName` | |
| `display_name` | `String` | |
| `start_requires_flags` | `Array[StringName]` | when it becomes available |
| `stages` | `Array[StringName]` | ordered stage ids; current stage stored in GameState |
| `completion_flag` | `StringName` | |
| `reward_money` | `int` | |
| `reward_items` | `Array[ItemData]` | equipment allowed too |

## Story flags

- Stored in the `GameState` autoload as `Dictionary[StringName, Variant]`
  (mostly `bool`, sometimes `int`).
- Naming: `<scope>_<subject>_<state>`, for example `main_<chapter>_<event>` or
  `sub_<substory_id>_<stage>`. The narrative docs decide the actual flags.
- A test will scan `data/` and fail on any flag that is read but never set.
- Weapon progress (ADR 0014): `unlocked_his_fathers_hands`, `weapon_mastery_<family>`
  (lower-case enum name, e.g. `weapon_mastery_one_handed_blunt`), `acquired_<item id>` for
  grails and personal weapons, `seen_paid_in_full_tape`.

## Firearms (ADR 0015)

- `FirearmRules` (data/weapons/firearm_rules.tres): accuracy_points, capacity, draw/fire/reload/
  holster recovery, elite/boss/party shot damage percent, taser_capacity, taser_power, ride_turns,
  boss_delay, panic_chance, hesitate_chance and the four morale statuses.
- `CharacterData` firearm group: carries_handgun, handgun_concealed, draw_trigger (losing,
  hurt_or_outnumbered, protect, vulnerable, decisive, always, never), is_elite, ignores_morale,
  panic_behavior (hesitate, flee, surrender).
- Holster pieces: data/equipment/holster/*.tres, family `handgun` or `taser`.
- Flags: `learned_taser_basics` (anyone may carry the Taser), `completion_<id>` for items tagged
  `completion`.

## Enemy intelligence (ADR 0016)

- `CharacterData` intelligence group: intelligence_tier (1-6), archetype (street_punk, thug, boxer,
  heavy, hustler, enforcer, shot_caller, professional, gunman, lieutenant, mastermind), traits
  (leader, coward, hired, loyal, professional, never_surrenders, cautious).
- `AbilityData.cooldown_turns`: enemy own turns before reuse.
- Status data/statuses/dev/ai_enraged.tres (loyal morale reaction).

## Relationships and progression (ADR 0017)

- `BondData` (data/progression/bonds/): id, display_name, first, second, rank_points, rewards.
- `RewardData`: id, title, rank, kind (duo, teach, contact, contact_power, kit, style_rank, flag,
  item, wholesale_discount, wholesale_item), character, field, amount, index, ability, item, contact_id.
- `TrainingData` (data/progression/training/): id, neighborhood, teacher, steps, rewards.
- `ProgressionEventData` (data/progression/events/): id, display_name, repeatable, requires_flag,
  bond_points, training, set_flags, reward_items.
- Flags: bond_points_<bond>, bond_rank_<bond>, training_<tree>, event_<id>, reward_<id>.
- Pair attacks: data/abilities/duos/*.tres (effect names the code path).

## Valuables (ADR 0018)

- `ValuableData` (data/valuables/, from docs/data/valuables.json): ItemData plus base_usd, rarity,
  category. price = base_usd * 100.
- `ItemData.keepsake`, `ItemData.quest_item`: never sold or discarded (data/keepsakes/).
- `ShopData`: buys (categories), wholesale_network, requires_flag, template (data/shops/templates/).
- `CharacterData.drops`: given once per encounter on the first win.
- `LootContainer`: loot_id, contents, counts, is_truck, owner_family, excluded, confrontation,
  confrontation_chance.
- Flags: looted_<id>, achievement_embezzlement, seen_fell_off_a_truck, seen_broken_laptop_with_darius,
  darius_storefront_open.

