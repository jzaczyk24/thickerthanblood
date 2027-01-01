class_name EstateRoom
extends Level
## One place on the DiStefano estate in Malba (ADR 0051): a painted screen with
## doors to its neighbours. Which year it shows comes from the story
## ([method story_era]); what is in it is set out here on arrival. The
## prologue's scripted kitchen is a different scene and is not touched by this.

## The year shown: the 1990 prologue, 2002, or after Ettore's death.
const ERA_1990: StringName = &"1990"
const ERA_2002: StringName = &"2002"
const ERA_AFTER: StringName = &"after"
## Set by the story when Ettore dies. Nothing sets it yet: that scene isn't
## written.
const ETTORE_DEAD_FLAG: StringName = &"story_ettore_dead"
const SCREEN := Vector2(640, 360)
const ATLAS_SUFFIX: Dictionary[StringName, String] = {ERA_1990: "early", ERA_2002: "now", ERA_AFTER: "late"}
const COUPE_ART: String = "res://assets/vehicles/2002/alex_coupe_side_w.png"
const COUPE_RECT := Rect2(464, 225, 166, 60)
const DUSK := Color(0.04, 0.1, 0.23, 0.53)
const PROPS: String = "res://assets/environment/pt06/malba_house/"
const BLOCK_SCENE: String = "res://src/world/props/placeholder_block.tscn"
const BLOCK_SCRIPT: String = "res://src/world/props/story_prop.gd"
const DRIVE_PROMPT: String = """== start
* Drive back to 14th Avenue. -> go
* Not yet. -> END
== go
~ do drive_home
-> END
"""

## The [EstatePlan] id of this place.
@export var room_id: String = ""

## The year this visit shows.
var era: StringName = ERA_2002

var _home_requested: bool = false


## Which year the story is in.
static func story_era() -> StringName:
	if GameState.is_flag_set(ETTORE_DEAD_FLAG):
		return ERA_AFTER
	var stage: String = str(GameState.get_flag(PrologueScene.STAGE_FLAG, ""))
	if not GameState.is_flag_set(&"pro_complete") and stage not in ["", "2002", "done"]:
		return ERA_1990
	return ERA_2002


func _ready() -> void:
	era = story_era()
	# A development session may look at any year (docs/adr/0047).
	var dev: GDScript = null
	if DevBuild.enabled() and DevBuild.in_session():
		dev = load("res://src/dev/malba_dev.gd") as GDScript
		var picked: StringName = dev.get(&"era_override")
		if picked != &"":
			era = picked
	_paint()
	_furnish()
	super()
	player.can_run = false
	if era == ERA_1990:
		_dress_as_teens()
	for child: Node in get_node(^"World").get_children():
		var door: Door = child as Door
		if door != null:
			door.offer_prompt(String(EstatePlan.room(String(door.name).trim_prefix("To_"))["prompt"]))
	if dev != null:
		var markers: Node2D = (dev.call(&"markers_for", room_id) as Node2D)
		add_child(markers)


func wears_2002_clothes() -> bool:
	return era != ERA_1990


## In 1990 Alex is a kid tagging along, not yet in the party.
func companion_id() -> StringName:
	return &"" if era == ERA_1990 else &"alex"


func _paint() -> void:
	var backdrop: Sprite2D = get_node(^"Ground/Backdrop")
	var entry: Dictionary = EstatePlan.room(room_id)
	var atlas: String = entry["atlas"]
	if atlas == "":
		backdrop.texture = load(EstatePlan.KITCHEN_ART)
		return
	backdrop.texture = load(EstatePlan.ART_DIR + atlas + ATLAS_SUFFIX[era] + ".png")
	var cell: Vector2 = backdrop.texture.get_size() / 2.0
	var tile: int = entry["tile"]
	backdrop.region_enabled = true
	backdrop.region_rect = Rect2(Vector2(tile % 2, tile / 2) * cell, cell).grow(-5.0)
	backdrop.scale = SCREEN / backdrop.region_rect.size


## The things that change with the year, on top of the painting. (Ettore's
## sedan is part of the driveway painting, and gone from the late one.)
func _furnish() -> void:
	match room_id:
		"driveway":
			if era != ERA_1990:
				_park_the_coupe()
		"kitchen":
			_set_the_kitchen()


## Alex's Adler B32, waiting to drive back.
func _park_the_coupe() -> void:
	var car: StoryProp = _prop("DiStefanoCar", COUPE_RECT.get_center() + Vector2(0, COUPE_RECT.size.y / 2.0),
			Vector2(COUPE_RECT.size.x, 34), load(COUPE_ART),
			Rect2(Vector2(-COUPE_RECT.size.x / 2.0, -COUPE_RECT.size.y), COUPE_RECT.size))
	car.reach = Vector2(190, 60)
	car.solid = true
	car.interactive = true
	if era == ERA_AFTER:
		car.art_modulate = Color(0.66, 0.72, 0.85)
	get_node(^"World").add_child(car)
	car.used.connect(func(_by: Node2D) -> void: ask_to_drive())


func _set_the_kitchen() -> void:
	var things: Array[Array] = [["BreakfastTable", "breakfast", Vector2(46, 360), Rect2(-46, -90, 92, 90), true]]
	if era != ERA_AFTER:
		things.append(["Keys", "keys", Vector2(134, 99), Rect2(-5.5, -13, 11, 13), false])
	if era == ERA_1990:
		things.append(["Groceries", "groceries", Vector2(214, 136), Rect2(-15, -36, 30, 34), false])
	elif era == ERA_2002:
		things.append(["Plates", "plates", Vector2(384, 135), Rect2(-13, -14, 26, 14), false])
		things.append(["Towel", "towel", Vector2(278, 137), Rect2(-13, -15, 26, 15), false])
	for thing: Array in things:
		var prop: StoryProp = _prop(thing[0], thing[2], Vector2((thing[3] as Rect2).size.x, 39 if thing[4] else 12),
				load(PROPS + String(thing[1]) + ".png"), thing[3])
		prop.solid = thing[4]
		get_node(^"World").add_child(prop)
	if era == ERA_AFTER:
		var dusk := ColorRect.new()
		dusk.name = "Dusk"
		dusk.color = DUSK
		dusk.size = SCREEN
		dusk.mouse_filter = Control.MOUSE_FILTER_IGNORE
		get_node(^"Ground").add_child(dusk)


func _prop(prop_name: String, base: Vector2, size: Vector2, art: Texture2D, art_rect: Rect2) -> StoryProp:
	var block: Node = (load(BLOCK_SCENE) as PackedScene).instantiate()
	block.set_script(load(BLOCK_SCRIPT))
	var prop: StoryProp = block as StoryProp
	prop.name = prop_name
	prop.position = base
	prop.size = size
	prop.footprint_height = size.y
	prop.color = Color(0, 0, 0, 0)
	prop.art = art
	prop.art_rect = art_rect
	return prop


## The sixteen-year-olds' sheets, as the prologue wears them.
func _dress_as_teens() -> void:
	var sheets: Dictionary[String, String] = {"Player": "sergio", "Alex": "alex"}
	for actor_name: String in sheets:
		var actor: Node = get_node_or_null("World/" + actor_name)
		if actor == null:
			continue
		var sprite: AnimatedSprite2D = actor.get_node(^"%Sprite")
		var frames: SpriteFrames = load(PrologueScene.CAST_DIR + sheets[actor_name] + "_1990_frames.tres")
		var animation: StringName = sprite.animation
		sprite.sprite_frames = frames
		sprite.offset = Vector2(0, -frames.get_frame_texture(&"idle_s", 0).get_height() / 2.0)
		sprite.play(animation if frames.has_animation(animation) else &"idle_s")


func ask_to_drive() -> void:
	if dialogue_box == null or dialogue_box.is_open():
		return
	_home_requested = false
	dialogue_box.event_raised.connect(_on_drive_event)
	dialogue_box.closed.connect(func() -> void:
		dialogue_box.event_raised.disconnect(_on_drive_event)
		if _home_requested:
			drive_home(), CONNECT_ONE_SHOT)
	dialogue_box.play(DialogueScript.parse(DRIVE_PROMPT))


func drive_home() -> void:
	CarStops.park(CarStops.WEST_STOP)
	GameState.set_location(WhitestoneStreet.WEST_LEVEL, &"car_west")
	if is_inside_tree():
		get_tree().change_scene_to_file.call_deferred(WhitestoneStreet.WEST_LEVEL)


func _on_drive_event(event_name: StringName) -> void:
	if event_name == &"drive_home":
		_home_requested = true
