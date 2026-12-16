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

## Placeholder starting money for the vertical slice, in cents.
const STARTING_MONEY: int = 2000

var money: int = STARTING_MONEY:
	set(value):
		money = maxi(value, 0)
var player: CharacterState = _new_player()
var inventory: Inventory = Inventory.new()
var level_path: String = ""
var spawn: StringName = &""

var _flags: Dictionary[StringName, Variant] = {}


## Back to a new game: starting money, no flags, no location.
func reset() -> void:
	money = STARTING_MONEY
	player = _new_player()
	inventory.clear()
	_flags.clear()
	level_path = ""
	spawn = &""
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


static func _new_player() -> CharacterState:
	var state := CharacterState.new(PLAYER_DATA)
	state.take_damage(state.get_max_health() - STARTING_HEALTH)
	return state
