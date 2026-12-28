class_name PrologueScene
extends Level
## Root script for the 1990 prologue's places (and the 2002 kitchen it ends
## in). Each place's own script is its director: it wires the props, zones
## and people built by tools/build_prologue.gd and plays the beats of James's
## playable script in order.
##
## The words live in data/dialogue/prologue_*.txt, one section per beat;
## directors only decide when a section plays. Story progress is kept in
## GameState flags (all named pro_*), so New Game clears every choice.

## Which beat a shared place is in: the Malba kitchen is the same scene in
## the evening, the next morning and in 2002.
const STAGE_FLAG: StringName = &"pro_stage"
const PROLOGUE_DIR: String = "res://src/levels/prologue/"
## James's Before Eleven cast (tools/bake_before_eleven.gd).
const CAST_DIR: String = "res://assets/characters/prologue/"
## James's Before Eleven portraits (PR 33).
const PORTRAITS: String = "res://assets/portraits/prologue/128/"
const PORTRAITS_1990: Dictionary[String, String] = {
	"sergio": PORTRAITS + "sergio_1990_", "alex": PORTRAITS + "alex_1990_",
	"dad": PORTRAITS + "dad_1990_", "mom": PORTRAITS + "mom_1990_",
	"ettore": PORTRAITS + "ettore_1990_", "lou": PORTRAITS + "lou_1990_",
	"baker": PORTRAITS + "baker_1990_", "kid": PORTRAITS + "kid_1990_", "darius": "res://assets/portraits/party/128/darius_1990_",
}
## 2002: the neighborhood's own set.
const PORTRAITS_2002: Dictionary[String, String] = DialoguePortraits.PARTY_2002

const MORALES_HOUSE: String = PROLOGUE_DIR + "morales_house.tscn"
const STREET: String = PROLOGUE_DIR + "street_1990.tscn"
const MALBA_HOUSE: String = PROLOGUE_DIR + "malba_house.tscn"
const ALEX_ROOM: String = PROLOGUE_DIR + "alex_room.tscn"
const SERGIO_ROOM: String = PROLOGUE_DIR + "sergio_room.tscn"
const LOU_LANDING: String = PROLOGUE_DIR + "lou_landing.tscn"
const BAKERY: String = PROLOGUE_DIR + "bakery.tscn"
const HINTS: String = "res://data/dialogue/prologue_hints.txt"
## Where the hand truck is between scenes: "" (under Lou's fridge), "pushed"
## (Sergio has the handles), "lou_stoop", "seller", "bakery".
const CART_FLAG: StringName = &"pro_cart_at"
const CARGO_FLAG: StringName = &"pro_cart_cargo"
## James's cutouts for what [method carry] shows, by its text.
const CARRIED_ART: Dictionary[String, String] = {
	"BAG": "res://assets/environment/prologue/derived/props/bag.png",
	"GOOD PLATES": "res://assets/environment/prologue/derived/props/plates.png",
}
## Where New Game starts.
const START: String = MORALES_HOUSE
## Playtest 06 sound plan: a light kitchen cue at home on the first morning,
## then 150th Street in full from meeting Alex until the car.
const STREET_CUE: StringName = &"150th_street"
const STREET_CUE_FADE: float = 0.4

## The Malba house's music by story state (Whitestone 09): the first evening,
## the return for the clothes, and 2002. Each falls back to the established
## house cue until the soundtrack has one by that name.
const MALBA_EARLY: StringName = &"malba_1990"
const MALBA_RETURN: StringName = &"malba_return"
const MALBA_2002: StringName = &"malba_2002"
const HOUSE_CUE: StringName = &"under_my_roof"

## The main dialogue file for this place.
@export_file("*.txt") var dialogue_path: String = ""
## 1990: Sergio and Alex use their sixteen-year-old sheets.
@export var teen_cast: bool = true

## Alex walking behind Sergio, if this place has him.
var alex: Follower
## The hand truck, if this place has it.
var cart: HandTruck
## Short on-screen instructions for the current step.
var hint: StageHint
var _scripts: Dictionary[String, DialogueScript] = {}
var _fade_rect: ColorRect
var _leaving: bool = false


func _ready() -> void:
	super()
	_step_out_of_the_walls()
	alex = get_node_or_null(^"World/Alex") as Follower
	cart = get_node_or_null(^"%HandTruck") as HandTruck
	if cart != null and get_cart_place() == "pushed":
		# Through a door with the handles in hand.
		cart.cargo = int(GameState.get_flag(CARGO_FLAG, 0)) as HandTruck.Cargo
		cart.grab(player)
	dialogue_box.portraits = PORTRAITS_1990 if teen_cast else PORTRAITS_2002
	if teen_cast:
		_dress(player.get_node(^"%Sprite"), CAST_DIR + "sergio_1990_frames.tres")
		if alex != null:
			_dress(alex.get_node(^"%Sprite"), CAST_DIR + "alex_1990_frames.tres")
	hint = StageHint.new()
	hint.name = "StageHint"
	hint.prompt = interact_prompt
	hint.dialogue_box = dialogue_box
	add_child(hint)
	var layer := CanvasLayer.new()
	layer.name = "Fade"
	layer.layer = 40
	add_child(layer)
	_fade_rect = ColorRect.new()
	_fade_rect.color = Color.BLACK
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_fade_rect)
	lock()
	_start.call_deferred()


## A save made before a room was laid out again can stand him inside a wall:
## he comes back at the room's own spawn instead.
func _step_out_of_the_walls() -> void:
	var feet: Vector2 = player.global_position + Vector2(0.0, -8.0)
	for node: Node in get_node(^"World").find_children("Solid*", "PlaceholderBlock", false, false):
		var block: PlaceholderBlock = node
		var solid := Rect2(block.global_position - Vector2(block.size.x / 2.0, block.size.y), block.size)
		if solid.has_point(feet):
			for spawn: Node in get_node(^"World").find_children("Spawn_*", "SpawnPoint", false, false):
				place_player(spawn as SpawnPoint)
				return


## 1990: nobody is wearing his 2002 clothes yet.
func wears_2002_clothes() -> bool:
	return false


## 1990: the kid following along isn't in the party yet.
func companion_id() -> StringName:
	return &""


## The beat this place is in (see [constant STAGE_FLAG]).
func get_stage() -> StringName:
	return StringName(str(GameState.get_flag(STAGE_FLAG, "")))


## Plays [param section] of a dialogue file in the dialogue box and returns
## when the box closes. The player can't move meanwhile.
func say(section: StringName, path: String = "") -> void:
	var file: String = dialogue_path if path.is_empty() else path
	if not _scripts.has(file):
		_scripts[file] = DialogueScript.load_file(file)
	dialogue_box.play(_scripts[file], section)
	if dialogue_box.is_open():
		await dialogue_box.closed


## [param cue] if the soundtrack has it, else the house cue.
func malba_cue(cue: StringName) -> StringName:
	return cue if MusicManager.manifest.has_cue(cue) else HOUSE_CUE


## Stops the player for a staged moment.
func lock() -> void:
	player.lock_controls(&"story")


func unlock() -> void:
	player.unlock_controls(&"story")


func is_locked() -> bool:
	return not player.controls_enabled


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, false, true).timeout


func fade_out(seconds: float = 0.6) -> void:
	var tween: Tween = create_tween()
	tween.tween_property(_fade_rect, ^"color:a", 1.0, seconds)
	await tween.finished


func fade_in(seconds: float = 0.6) -> void:
	var tween: Tween = create_tween()
	tween.tween_property(_fade_rect, ^"color:a", 0.0, seconds)
	await tween.finished


## Black at once, for a hard cut.
func cut_to_black() -> void:
	_fade_rect.color.a = 1.0


## Walks the player to [param point] as part of a staged move.
func walk_player_to(point: Vector2, speed: float = 90.0, face_after: Vector2 = Vector2.ZERO) -> void:
	var step: Vector2 = point - player.global_position
	if step.length() > 0.5:
		player.facing = Direction8.snap(step)
		player.scripted_moving = true
		var tween: Tween = create_tween()
		tween.tween_property(player, ^"global_position", point, step.length() / speed)
		await tween.finished
		player.scripted_moving = false
	if face_after != Vector2.ZERO:
		player.facing = face_after


## Shows the hint [param id] from data/dialogue/prologue_hints.txt, for
## [param seconds] or until cleared when 0.
func show_hint(id: StringName, seconds: float = 3.0) -> void:
	if not _scripts.has(HINTS):
		_scripts[HINTS] = DialogueScript.load_file(HINTS)
	hint.show_text(str(_scripts[HINTS].sections[id][0]["text"]), seconds)


## Fades out and goes to [param level] at [param spawn], with the shared
## places set to [param stage].
func go_to(level: String, spawn: StringName, stage: StringName, fade_seconds: float = 0.8) -> void:
	if _leaving:
		return
	_leaving = true
	lock()
	if fade_seconds > 0.0:
		await fade_out(fade_seconds)
	else:
		cut_to_black()
	GameState.set_flag(STAGE_FLAG, String(stage))
	if cart != null and cart.is_pushed():
		set_cart_place("pushed", cart.cargo)
	GameState.set_location(level, spawn)
	get_tree().change_scene_to_file.call_deferred(level)


## Shows what Sergio is carrying (the bag, the good plates) in his hands,
## James's cutout. Things with no art yet (socks) just aren't drawn. Empty
## text clears it.
func carry(text: String) -> void:
	var old: Node = player.get_node_or_null(^"Carried")
	if old != null:
		old.free()
	if text.is_empty():
		return
	var marker := CarriedItem.new(CarriedItem.Hold.FRONT if text == "GOOD PLATES" else CarriedItem.Hold.SIDE)
	marker.name = "Carried"
	var art_path: String = CARRIED_ART.get(text, "")
	var item := Sprite2D.new()
	item.name = "Art"
	if not art_path.is_empty():
		item.texture = load(art_path)
	marker.add_child(item)
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override(&"font_size", 8)
	label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	label.add_theme_constant_override(&"outline_size", 3)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size = Vector2(96, 12)
	label.position = Vector2(-48, -18)
	# The name is for reviewers (F3), not floated over Sergio in play.
	label.visible = false
	if art_path.is_empty():
		label.add_to_group(&"debug_only")
	marker.add_child(label)
	player.add_child(marker)


func get_carried() -> String:
	var marker: Node = player.get_node_or_null(^"Carried")
	return "" if marker == null else (marker.get_child(1) as Label).text


func get_cart_place() -> String:
	return str(GameState.get_flag(CART_FLAG, ""))


func set_cart_place(place: String, cargo: int = -1) -> void:
	GameState.set_flag(CART_FLAG, place)
	if cargo >= 0:
		GameState.set_flag(CARGO_FLAG, cargo)


## Holds one of James's action poses on [param actor] (the player or an
## NPC): push, carry, seated, reach_high, hold_wire, cradle, reach_back.
## They are drawn facing east; [param west] mirrors them. A walk ends the
## pose unless [param kept_walking]. Actors without the pose keep standing.
func pose(actor: Node2D, pose_name: StringName, west: bool = false, kept_walking: bool = false) -> void:
	var sprite: DirectionalSprite = actor.get_node_or_null(^"%Sprite") as DirectionalSprite
	if sprite != null:
		sprite.set_pose(pose_name, west, true, kept_walking)


func unpose(actor: Node2D) -> void:
	var sprite: DirectionalSprite = actor.get_node_or_null(^"%Sprite") as DirectionalSprite
	if sprite != null:
		sprite.clear_pose()


## Holds one cell of another sheet on [param npc], for a moment of contact
## (a drawer pulled, a plate dried) their own sheet doesn't have.
func hold_cell(npc: Npc, sheet: String, animation: StringName, cell: int) -> void:
	var sprite: DirectionalSprite = npc.get_node(^"%Sprite")
	sprite.sprite_frames = load(sheet)
	sprite.play(animation)
	sprite.pause()
	sprite.frame = cell


## Back to their own sheet, standing.
func release_cell(npc: Npc) -> void:
	(npc.get_node(^"%Sprite") as DirectionalSprite).sprite_frames = npc.frames
	npc.face(npc.facing)


## Takes Alex off the leader, to stage him by hand.
func hold_alex() -> void:
	if alex != null:
		alex.leader = null


## Alex falls in behind Sergio again.
func release_alex() -> void:
	if alex != null:
		alex.leader = player


## A child of the World node, by name, typed by the caller.
func world_node(node_name: String) -> Node:
	return get_node(NodePath("World/" + node_name))


## First beat of this place; directors override it. Called once the scene
## is in the tree, with the player locked and the screen black.
func _begin() -> void:
	await fade_in()
	unlock()


func _start() -> void:
	await _begin()


func _dress(sprite: AnimatedSprite2D, frames_path: String) -> void:
	var frames: SpriteFrames = load(frames_path)
	var animation: StringName = sprite.animation
	sprite.sprite_frames = frames
	sprite.offset = Vector2(0, -frames.get_frame_texture(&"idle_s", 0).get_height() / 2.0)
	sprite.play(animation if frames.has_animation(animation) else &"idle_s")
