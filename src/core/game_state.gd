class_name GameStateNode
extends Node
## The game's mutable progress: money, story flags and where the player is.
## Registered as the [code]GameState[/code] autoload, the project's only one
## (ADR 0006). Content Resources never change at runtime; this does.
##
## Money is whole cents, so prices like $1.50 stay exact.

signal money_changed(cents: int)
signal flag_changed(flag: StringName, value: Variant)
signal location_changed(level_path: String, spawn: StringName)

## Placeholder player stats until James sets real ones.
const PLAYER_DATA: CharacterData = preload("res://data/characters/player.tres")
## The pizzeria loop starts the player hurt so eating visibly heals
## (docs/MILESTONE_0_1.md). Placeholder, not a story choice.
const STARTING_HEALTH: int = 60

const GAME_OVER_SCENE: String = "res://src/ui/game_over.tscn"
const TITLE_SCENE: String = "res://src/ui/title_screen.tscn"
const COMBAT_SCENE: String = "res://src/combat/combat_scene.tscn"
## The 2002 walkaround: where the prologue's last door leads, and the
## developer shortcut's destination.
const FIRST_LEVEL: String = "res://src/levels/whitestone_150th_st/whitestone_150th_st.tscn"
## Where New Game starts: the 1990 prologue, in the Morales kitchen.
const NEW_GAME_LEVEL: String = "res://src/levels/prologue/morales_house.tscn"

## Placeholder starting money for the vertical slice, in cents.
const STARTING_MONEY: int = 2000

var money: int = STARTING_MONEY:
	set(value):
		money = maxi(value, 0)
var player: CharacterState = _new_player()
## The party's shared bag ([member party]'s inventory).
var inventory: Inventory = Inventory.new()
## Sergio (party[0], [member player]) and whoever has joined, sharing
## [member inventory] and the wardrobe of looks.
var party: Party = _new_party(player, inventory)
var level_path: String = ""
var spawn: StringName = &""
## The fight in progress, between [method start_encounter] and
## [method finish_encounter]; null otherwise.
var encounter: EncounterData
## Where the player stood when the fight started, to come back to after a
## win. Only used when [member has_return_point] is true.
var return_position: Vector2 = Vector2.ZERO
var return_facing: Vector2 = Vector2.DOWN
var has_return_point: bool = false

var _flags: Dictionary[StringName, Variant] = {}


## Back to a new game: starting money, no flags, no location.
func reset() -> void:
	money = STARTING_MONEY
	player = _new_player()
	inventory.clear()
	party = _new_party(player, inventory)
	_flags.clear()
	level_path = ""
	spawn = &""
	encounter = null
	has_return_point = false
	money_changed.emit(money)


func add_money(cents: int) -> void:
	assert(cents >= 0, "use spend_money to take money away")
	money += cents
	money_changed.emit(money)


func can_afford(cents: int) -> bool:
	return cents <= money


## Takes [param cents] if the player has enough. Returns false and changes
## nothing otherwise.
func spend_money(cents: int) -> bool:
	assert(cents >= 0, "price can't be negative")
	if not can_afford(cents):
		return false
	money -= cents
	money_changed.emit(money)
	return true


## A flag's value, or [param default] if it was never set.
func get_flag(flag: StringName, default: Variant = false) -> Variant:
	return _flags.get(flag, default)


## True if the flag is set to anything other than false, 0 or null.
func is_flag_set(flag: StringName) -> bool:
	return bool(_flags.get(flag, false))


func set_flag(flag: StringName, value: Variant = true) -> void:
	if _flags.has(flag) and _flags[flag] == value:
		return
	_flags[flag] = value
	flag_changed.emit(flag, value)


func clear_flag(flag: StringName) -> void:
	if _flags.erase(flag):
		flag_changed.emit(flag, null)


## Every flag that is set, for saving and debugging. A copy.
func get_flags() -> Dictionary[StringName, Variant]:
	return _flags.duplicate()


## Records where the player is: a level scene and a named spawn point in it.
func set_location(new_level_path: String, new_spawn: StringName) -> void:
	level_path = new_level_path
	spawn = new_spawn
	location_changed.emit(level_path, spawn)


## Remembers the fight and where the player is standing in the current
## level. The caller then changes to the combat scene.
func start_encounter(fight: EncounterData, at: Vector2, facing: Vector2) -> void:
	encounter = fight
	return_position = at
	return_facing = facing
	has_return_point = true


## Applies the result of the fight in progress: on the first win, the
## rewards and the won flag. Returns the scene to go to next: back to the
## level after a win, the game over screen after a loss.
func finish_encounter(won: bool) -> String:
	var fight: EncounterData = encounter
	encounter = null
	if not won:
		has_return_point = false
		return GAME_OVER_SCENE
	if fight != null and not is_flag_set(fight.get_won_flag()):
		if fight.reward_money > 0:
			add_money(fight.reward_money)
		for item: ItemData in fight.reward_items:
			party.acquire(item)
		set_flag(fight.get_won_flag())
	return level_path


## Ends the fight in progress without a result (the party got away): no
## reward, no won flag. Returns the scene to go back to.
func leave_encounter() -> String:
	encounter = null
	return level_path


static func _new_party(lead: CharacterState, bag: Inventory) -> Party:
	var group := Party.new(bag)
	group.add_member(lead)
	return group


static func _new_player() -> CharacterState:
	var state := CharacterState.new(PLAYER_DATA)
	state.take_damage(state.get_max_health() - STARTING_HEALTH)
	return state
