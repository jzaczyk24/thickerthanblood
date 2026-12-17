extends RefCounted
## Shared pieces for the level generator scripts in tools/. Static helpers
## only; preload it: `const Parts := preload("res://tools/level_parts.gd")`.
##
## Door and SpawnPoint are loaded at run time, not named as types: a `-s`
## tool script is compiled before autoloads exist, and Door uses GameState.

const DOOR_SCRIPT: String = "res://src/world/door.gd"
const SPAWN_SCRIPT: String = "res://src/world/spawn_point.gd"
const ENCOUNTER_SCRIPT: String = "res://src/world/encounter_trigger.gd"


static func own(root: Node, parent: Node, child: Node) -> void:
	parent.add_child(child)
	child.owner = root


## A walk-in [Door] covering [param rect] (level pixels).
static func add_door(root: Node, parent: Node, door_name: String, rect: Rect2, target_level: String, target_spawn: StringName) -> Area2D:
	var door := Area2D.new()
	door.set_script(load(DOOR_SCRIPT))
	door.name = door_name
	door.position = rect.get_center()
	door.set(&"target_level", target_level)
	door.set(&"target_spawn", target_spawn)
	own(root, parent, door)
	var shape := CollisionShape2D.new()
	shape.name = "Shape"
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	own(root, door, shape)
	return door


## A walk-in EncounterTrigger at [param at] with a [param size] touch area.
static func add_encounter(root: Node, parent: Node, trigger_name: String, at: Vector2, encounter_path: String, size: Vector2 = Vector2(28, 28)) -> Area2D:
	var trigger := Area2D.new()
	trigger.set_script(load(ENCOUNTER_SCRIPT))
	trigger.name = trigger_name
	trigger.position = at
	trigger.set(&"encounter", load(encounter_path))
	own(root, parent, trigger)
	var shape := CollisionShape2D.new()
	shape.name = "Shape"
	var box := RectangleShape2D.new()
	box.size = size
	shape.shape = box
	shape.position = Vector2(0, -8)
	own(root, trigger, shape)
	return trigger


## Alex, walking behind [param leader] (James, 2026-12-17).
static func add_follower(root: Node, parent: Node, leader: Node2D) -> Node2D:
	var follower: Node2D = (load("res://src/actors/follower/follower.tscn") as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	follower.name = "Alex"
	follower.position = leader.position + Vector2(0, -40)
	own(root, parent, follower)
	follower.set(&"leader", leader)
	return follower


static func add_spawn(root: Node, parent: Node, id: StringName, at: Vector2, facing: Vector2) -> Marker2D:
	var spawn := Marker2D.new()
	spawn.set_script(load(SPAWN_SCRIPT))
	spawn.name = "Spawn_" + String(id)
	spawn.set(&"id", id)
	spawn.position = at
	spawn.set(&"facing", facing)
	own(root, parent, spawn)
	return spawn


## Four world-boundary edges around a level of [param size_px].
static func add_bounds(root: Node, size_px: Vector2) -> void:
	var bounds := StaticBody2D.new()
	bounds.name = "Bounds"
	bounds.collision_mask = 0
	own(root, root, bounds)
	var edges: Array[Array] = [
		[Vector2.DOWN, 0.0], [Vector2.UP, -size_px.y],
		[Vector2.RIGHT, 0.0], [Vector2.LEFT, -size_px.x],
	]
	for i: int in edges.size():
		var shape := WorldBoundaryShape2D.new()
		shape.normal = edges[i][0]
		shape.distance = edges[i][1]
		var collision := CollisionShape2D.new()
		collision.name = "Edge%d" % i
		collision.shape = shape
		own(root, bounds, collision)


## The level's [DialogueBox], wired to lock [param player]. Loaded, not typed,
## for the same reason as doors (it reads GameState).
static func add_dialogue_box(root: Node, player: Node) -> CanvasLayer:
	var box: CanvasLayer = (load("res://src/ui/dialogue_box.tscn") as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	own(root, root, box)
	box.unique_name_in_owner = true
	box.set(&"player", player)
	return box


## The shop menu and the item menu, wired to lock [param player]. Returns the
## shop menu for NPCs that sell things.
static func add_menus(root: Node, player: Node) -> CanvasLayer:
	var shop_menu := CanvasLayer.new()
	shop_menu.set_script(load("res://src/ui/shop_menu.gd"))
	shop_menu.name = "ShopMenu"
	own(root, root, shop_menu)
	shop_menu.unique_name_in_owner = true
	shop_menu.set(&"player", player)
	var item_menu := CanvasLayer.new()
	item_menu.set_script(load("res://src/ui/item_menu.gd"))
	item_menu.name = "ItemMenu"
	own(root, root, item_menu)
	item_menu.unique_name_in_owner = true
	item_menu.set(&"player", player)
	return shop_menu


## An NPC that talks through [param box]. [param talk_reach] grows its
## Interactable downward, for talking across a counter.
static func add_npc(root: Node, parent: Node, npc_name: String, at: Vector2, dialogue_path: String, box: Node, talk_reach: float = 0.0) -> Node2D:
	var npc: Node2D = (load("res://src/actors/npc/npc.tscn") as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	npc.name = npc_name
	npc.position = at
	npc.set(&"dialogue_path", dialogue_path)
	own(root, parent, npc)
	npc.set(&"dialogue_box", box)
	npc.set(&"talk_reach", talk_reach)
	return npc
