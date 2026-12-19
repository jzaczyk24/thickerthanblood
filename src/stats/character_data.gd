class_name CharacterData
extends Resource
## Who a character is: authored, read-only at runtime. Mutable values
## (current health and stamina) live in [CharacterState]. Enemies use it too.

@export var id: StringName = &""
@export var display_name: String = ""
@export var base_stats: StatBlock = StatBlock.new()
## The one special ability this character can use in combat, if any.
@export var special: AbilityData
## Enemies only: chance, 0 to 1, of using [member special] on a turn when
## there's enough stamina for it.
@export_range(0.0, 1.0) var special_chance: float = 0.0
## Combat skills to choose from (shared-rule moves; character kits come
## later). Empty means just [member special].
@export var skills: Array[AbilityData] = []

## Combat kit (Sergio's styles, Alex's phonebook, Dee's Heat, Tina's Triage);
## null for none.
@export var kit: KitData
## Bosses resist removal, seals and instant knockouts.
@export var is_boss: bool = false
## Move tags this fighter is weak to (AbilityData.tags): +25% damage.
@export var weaknesses: Array[StringName] = []
## What Five Finger Discount can lift, once.
@export var steal_item: ItemData
## Weapon and holster families this character won't use (Tina refuses
## lethal blades and firearms).
@export var refused_families: Array[EquipmentData.Family] = []
## Families this character favors, for menus. No rule reads it.
@export var favored_families: Array[EquipmentData.Family] = []

@export_group("Look")
## Small portrait for the turn order and party panel (64x64 set). Enemies
## without one show their initial.
@export var portrait: Texture2D
## Battle sprite; empty uses the placeholder figure.
@export var battle_frames: SpriteFrames
## Battle sprite frame height, for placing it on the ground line.
@export var battle_sprite_height: int = 48
