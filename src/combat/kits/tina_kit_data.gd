class_name TinaKitData
extends KitData
## Tina's kit: Triage charges spent by standing orders that react on their
## own, her passives and Golden Hour.

@export var max_charges: int = 3
@export var start_charges: int = 3

@export_group("Standing orders")
## The minor orders in priority order; Emergency Response always resolves
## first. Ids: stabilize, clear_head, keep_moving.
@export var priority: Array[StringName] = [&"stabilize", &"clear_head", &"keep_moving"]
## Orders switched on at the start of a fight (emergency_response too).
@export var enabled_orders: Array[StringName] = [&"emergency_response", &"stabilize", &"clear_head", &"keep_moving"]
## Charges the minor orders leave untouched, kept for Emergency Response.
@export var reserve: int = 0
@export var emergency_cost: int = 3
@export var stabilize_cost: int = 1
@export var clear_head_cost: int = 1
@export var keep_moving_cost: int = 1
## Stabilize: someone living drops below this HP percentage.
@export var stabilize_threshold: int = 25
## Stabilize heals this percentage of max HP (TEC adds to it).
@export var stabilize_heal_percent: int = 30

@export_group("Recharge")
## After each of her normal actions.
@export var charges_per_action: int = 1
## Extra when that action prevented damage or cleansed a status.
@export var charges_for_care: int = 1
## Moves with this tag count as preventing damage.
@export var prevent_tag: StringName = &"prevent"

@export_group("Passives")
## Professional Courtesy: healing items she uses restore this much more.
@export var item_bonus_percent: int = 25
## Situational Awareness: fewer ambushes. No ambushes exist yet.
@export var ambush_reduction_percent: int = 50
## Long Shift: from her Nth turn on, skills cost this percent of their SP.
@export var long_shift_after_turns: int = 4
@export var long_shift_cost_percent: int = 75
## Do No Harm: her finishing hits are nonlethal.
@export var nonlethal: bool = true

@export_group("Golden Hour")
@export var golden_marks: int = 5
@export var start_golden: int = 0
@export var golden_line: String = "Everybody look at me. We're going home."
## Survive one fatal hit until their next action.
@export var golden_status: StatusData
@export var golden_portrait: Texture2D
@export var order_portrait: Texture2D
@export var stabilize_portrait: Texture2D
@export var exhausted_portrait: Texture2D


func create() -> CombatKit:
	return TinaKit.new()


func cost_of_order(order: StringName) -> int:
	match order:
		&"emergency_response":
			return emergency_cost
		&"stabilize":
			return stabilize_cost
		&"clear_head":
			return clear_head_cost
		&"keep_moving":
			return keep_moving_cost
	return 1


static func order_name(order: StringName) -> String:
	match order:
		&"emergency_response":
			return "Emergency Response"
		&"stabilize":
			return "Stabilize"
		&"clear_head":
			return "Clear Head"
		&"keep_moving":
			return "Keep Moving"
	return String(order)
