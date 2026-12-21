class_name DariusKitData
extends KitData
## Darius's kit: Heat Check (0-5, each level adding to the last), his passives
## and Everything Must Go.

@export var max_heat: int = 5
@export var start_heat: int = 0

@export_group("Juke")
## Juke (James, 2026-12-20): "should cost a turn and one Heat". The next
## attack aimed at Darius misses, guaranteed.
@export var juke_cost: int = 1
## Work the Juke turn adds (PLACEHOLDER: a standard turn).
@export var juke_recovery: float = TurnTimeline.STANDARD
@export var juke_status: StatusData

@export_group("Heat tiers (cumulative)")
## 1: SPD.
@export var tier_speed_percent: int = 10
## 2: critical chance, in points.
@export var tier_crit_points: int = 15
## 3: an extra hit on his basic attack, as extra power.
@export var tier_extra_hit_power: int = 50
## 4: evasion and counter chance, in points.
@export var tier_evasion_points: int = 25
@export var tier_counter_points: int = 25
## 5: damage, in percent (and the ultimate).
@export var tier_damage_percent: int = 20
## What each level adds, for the Heat check (index = level - 1).
@export var tier_text: PackedStringArray = [
	"+10% SPD", "+15 crit", "Extra basic hit", "+25 evasion and counter", "Damage up, Everything Must Go",
]
## Sprite direction per level (0-5), until the animations exist.
@export var tier_look: PackedStringArray = [
	"Bouncing on his toes", "Shoulders loosen", "Crooked grin", "Crossover step",
	"Ducks and slips in rhythm", "Practically dancing",
]

@export_group("Passives")
## First Come, First Served: work taken off his first turn.
@export var opening_advance: int = 35
## Friends and Family: participating vendors' prices drop this much.
## Read by shops once Darius travels with the party; the lab can't show it.
@export var vendor_discount_percent: int = 10
## Sold Out: better rare drop odds. No drops exist yet.
@export var rare_drop_bonus_percent: int = 10
## Fresh Out the Box: SPD while wearing equipment with this tag.
@export var sneaker_tag: StringName = &"premium_sneakers"
@export var sneaker_speed_percent: int = 10

@export_group("ATB (ADR 0025)")
## Always Be Closing: work taken off his next turn when his own action
## knocks an enemy out. Once per action, never below an empty refill.
@export var closing_refund_work: int = 30
## Running on Fumes: his gauge fills faster below this much HP...
@export_range(1, 100) var fumes_threshold_percent: int = 50
## ...up to this much faster at or below [member fumes_floor_percent] HP.
@export var fumes_max_percent: int = 20
@export_range(0, 99) var fumes_floor_percent: int = 20
## Easy Money: extra damage on an enemy that is staggered, left open or
## recovering from a heavy commitment ([method Battle.is_vulnerable]).
@export var easy_money_percent: int = 25

@export_group("Skills")
@export_range(0, 100) var double_chance: int = 50
## Run It Back: extra power on the repeat.
@export var run_it_back_bonus: int = 50
## Final Sale: power and hits grow with the Heat cashed out.
@export var final_sale_base_power: int = 60
@export var final_sale_heat_power: int = 50

@export_group("Everything Must Go")
## Total power of the routine, however many moves it draws on.
@export var emg_total_power: int = 600
## Share of the hits on the chosen enemy when others are standing.
@export var emg_focus_percent: int = 60
## The scuff: one more hit, always critical.
@export var scuff_power: int = 150
@export var handoff_line: String = "Hold this."
## Shown when Sergio is down (or absent) and Darius keeps the chain.
@export var pocket_note: String = "Darius pockets the chain himself."
@export var scuff_line: String = "Oh, you motherfucker."
@export var hot_portrait: Texture2D
@export var scuff_portrait: Texture2D
## Who gets the chain: the party member with this character id.
@export var chain_holder: StringName = &"player"


func create() -> CombatKit:
	return DariusKit.new()
