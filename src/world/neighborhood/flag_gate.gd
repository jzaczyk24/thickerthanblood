class_name FlagGate
extends Node
## Shows or hides its parent by story flags: the persistent world state
## (the package on the porch, the guy who's gone once he's had directions).
## On an [Npc] it uses [method Npc.set_present]; on anything else it hides
## the node and switches off its collision and interaction.

## Shown only while this flag is set (empty: always).
@export var show_if: StringName = &""
## With [member show_if]: shown only while the flag equals this (as text).
@export var show_if_value: String = ""
## With [member show_if]: this flag shows it too (a finished quest in a save
## from before [member show_if] existed).
@export var or_show_if: StringName = &""
## Hidden while this flag is set.
@export var hide_if: StringName = &""
## False decides once, when the level loads: whoever leaves mid-visit
## stays until the player comes back.
@export var live: bool = true


func _ready() -> void:
	apply.call_deferred()
	if live:
		GameState.flag_changed.connect(_on_flag_changed)


func should_show() -> bool:
	if show_if != &"" and not (or_show_if != &"" and truthy(GameState.get_flag(or_show_if))):
		var value: Variant = GameState.get_flag(show_if)
		if show_if_value != "":
			if str(value) != show_if_value:
				return false
		elif not truthy(value):
			return false
	if hide_if != &"" and truthy(GameState.get_flag(hide_if)):
		return false
	return true


func apply() -> void:
	var target: Node = get_parent()
	if target == null:
		return
	var present: bool = should_show()
	if target.has_method(&"set_present"):
		target.call(&"set_present", present)
		return
	if target is CanvasItem:
		(target as CanvasItem).visible = present
	_switch(target, present)


## A flag value read as on or off (text flags are on unless empty).
static func truthy(value: Variant) -> bool:
	if value == null:
		return false
	if value is bool:
		return value
	if value is int or value is float:
		return value != 0
	if value is String or value is StringName:
		return str(value) != ""
	return true


static func _switch(node: Node, on: bool) -> void:
	for child: Node in node.get_children():
		if child is CollisionShape2D:
			(child as CollisionShape2D).set_deferred(&"disabled", not on)
		elif child is Interactable:
			(child as Interactable).enabled = on
		if not child is FlagGate:
			_switch(child, on)


func _on_flag_changed(flag: StringName, _value: Variant) -> void:
	if flag == show_if or flag == or_show_if or flag == hide_if:
		apply()
