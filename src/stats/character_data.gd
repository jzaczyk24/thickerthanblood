class_name CharacterData
extends Resource
## Who a character is: authored, read-only at runtime. Mutable values
## (current health and stamina) live in [CharacterState]. Enemies use it too.

@export var id: StringName = &""
@export var display_name: String = ""
@export var base_stats: StatBlock = StatBlock.new()
## What levels add to [member base_stats]; null for someone who never grows
## (enemies).
@export var growth: GrowthData
## The one special ability this character can use in combat, if any.
@export var special: AbilityData
## Enemies only: chance, 0 to 1, of using [member special] on a turn when
## there's enough stamina for it.
@export_range(0.0, 1.0) var special_chance: float = 0.0
## Combat skills to choose from (shared-rule moves; character kits come
## later). Empty means just [member special].
@export var skills: Array[AbilityData] = []

## Combat kit (Sergio's styles, Alex's phonebook, Darius's Heat, Tina's Triage);
## null for none.
@export var kit: KitData
## Bosses resist removal, seals and instant knockouts.
@export var is_boss: bool = false
## Move tags this fighter is weak to (AbilityData.tags): +25% damage.
@export var weaknesses: Array[StringName] = []
## What Five Finger Discount can lift, once.
@export var steal_item: ItemData
## Valuables (or anything) it drops when its encounter is won, once
## (ADR 0018). How it was beaten doesn't matter: no extra drops for guns.
@export var drops: Array[ItemData] = []
## Weapon and holster families this character won't use (Tina refuses
## lethal blades and firearms).
@export var refused_families: Array[EquipmentData.Family] = []
## Families this character favors, for menus. No rule reads it.
@export var favored_families: Array[EquipmentData.Family] = []

@export_group("Firearms")
## Carries a handgun (enemies; the party uses the Holster slot).
@export var carries_handgun: bool = false
## The handgun is hidden until drawn: the player doesn't know who carries.
@export var handgun_concealed: bool = true
## What prompts them to consider a draw (docs/COMBAT_DESIGN.md, "Who draws
## first"): &"losing" (street punk), &"hurt_or_outnumbered" (experienced
## thug), &"protect" (enforcer), &"vulnerable" (professional hitman),
## &"decisive" (Volkov). A prompt is never a draw by itself: the escalation
## roll (Firearms.draw_odds) weighs fear, aggression and morale. &"always" and
## &"never" are scripted (tests, the lab): no roll.
@export var draw_trigger: StringName = &"losing"
## Appetite for violence, 0-100: raises the odds of drawing when prompted.
@export_range(0, 100) var aggression: int = 30
## Steadiness, 0-100: a confident fighter keeps the gun holstered. Falls as
## allies go down; Panic and Resolve move it (unless ignores_morale).
@export_range(0, 100) var morale: int = 60
## Fear they start with, 0-100, before getting hurt or outnumbered (Volkov's
## last movement: "fear narrows his options").
@export_range(0, 100) var base_fear: int = 0
## A shot seriously hurts instead of taking them out.
@export var is_elite: bool = false
## Morale effects never apply (Volkov). A draw against them still spends
## the encounter's roll.
@export var ignores_morale: bool = false
## How Panic shows: &"hesitate", &"flee" or &"surrender" (they leave the fight).
@export var panic_behavior: StringName = &"hesitate"

@export_group("Intelligence")
## Experience, I-VI (docs/COMBAT_DESIGN.md, "How enemies make decisions";
## ADR 0016). Tier I keeps the simple weighted pick at the nearest threat;
## II and up score every legal move with what they can see.
@export_range(1, 6) var intelligence_tier: int = 1
## The enemy's job, which shapes what it prefers to do: &"street_punk",
## &"thug", &"boxer", &"heavy", &"hustler", &"enforcer", &"shot_caller",
## &"professional", &"gunman", &"lieutenant", &"mastermind".
@export var archetype: StringName = &""
## Personality for morale and aggression: &"leader" (others react when they
## fall), &"coward" (may surrender), &"hired" (runs when the leader falls),
## &"loyal" (enraged when an ally falls), &"professional" (covers a retreat),
## &"never_surrenders", &"cautious" (guards more).
@export var traits: Array[StringName] = []
## Points the fighter always has, like a stance that never ends: &"counter",
## &"evasion", &"crit" (the retired boxer's counters and footwork).
@export var innate_points: Dictionary[StringName, int] = {}

@export_group("Look")
## Small portrait for the turn order and party panel (64x64 set). Enemies
## without one show their initial.
@export var portrait: Texture2D
## Battle sprite; empty uses the placeholder figure.
@export var battle_frames: SpriteFrames
## Battle sprite frame height, for placing it on the ground line.
@export var battle_sprite_height: int = 48
