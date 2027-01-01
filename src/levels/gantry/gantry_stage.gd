class_name GantryStage
extends Control
## The finale's cinematic stage (GP01): one of James's plates, with the
## characters as their own layers on top so each can be placed, turned,
## posed and walked, and the confrontation portraits: Sergio's side on the
## left, Volkov on the right.

const CINEMA: String = "res://assets/environment/gantry/cinema/"
const BATTLE: String = "res://assets/environment/gantry/battle/"
const FRAMES: Dictionary[StringName, String] = {
	&"player": "res://assets/characters/sergio/sergio_frames.tres",
	&"alex": "res://assets/characters/alex/alex_frames.tres",
	&"darius": "res://assets/characters/darius/darius_frames.tres",
	&"tina": "res://assets/characters/tina/tina_frames.tres",
	&"volkov": "res://assets/combat/enemies/volkov/volkov_i_battle.tres",
}
## Where each portrait sits, above the dialogue box.
const LEFT_PORTRAIT := Vector2(8, 118)
const RIGHT_PORTRAIT := Vector2(504, 118)
const WALK_SPEED: float = 70.0
## The storyboard of the reference package, shot by shot: {title, plate,
## movement (-1: a cinematic), beat (the BossHud portrait beat, -1: none)}.
## The movement shots play inside the fight; "Alex" is the HUD's cut before
## Sergio's smile.
const SHOTS: Array[Dictionary] = [
	{"title": "Across the River", "plate": "across_the_river", "movement": -1, "beat": -1},
	{"title": "The settlement", "plate": "settlement", "movement": -1, "beat": -1},
	{"title": "I  Just Business", "plate": "01_just_business", "movement": 0, "beat": 0},
	{"title": "I  Just Business", "plate": "01_just_business", "movement": 0, "beat": 1},
	{"title": "I  Just Business", "plate": "01_just_business", "movement": 0, "beat": 2},
	{"title": "II  Collateral Damage", "plate": "02_collateral_damage", "movement": 1, "beat": 3},
	{"title": "II  Collateral Damage", "plate": "02_collateral_damage", "movement": 1, "beat": 4},
	{"title": "Alex", "plate": "03_his_fathers_son", "movement": 2, "beat": -1},
	{"title": "III  His Father's Son", "plate": "03_his_fathers_son", "movement": 2, "beat": 5},
	{"title": "III  His Father's Son", "plate": "03_his_fathers_son", "movement": 2, "beat": 6},
	{"title": "III  His Father's Son", "plate": "03_his_fathers_son", "movement": 2, "beat": 7},
	{"title": "After the fight", "plate": "aftermath", "movement": -1, "beat": -1},
	{"title": "His Father's Son", "plate": "his_fathers_son", "movement": -1, "beat": -1},
]

var actors: Dictionary[StringName, AnimatedSprite2D] = {}
var left_face: TextureRect
var right_face: TextureRect

var _plate: TextureRect
var _cast: Node2D
var plate_id: String = ""


static func plate_path(id: String) -> String:
	return (BATTLE if id.begins_with("0") else CINEMA) + id + ".png"


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate = TextureRect.new()
	_plate.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_plate)
	_cast = Node2D.new()
	_cast.y_sort_enabled = true
	add_child(_cast)
	left_face = _face(LEFT_PORTRAIT)
	right_face = _face(RIGHT_PORTRAIT)


## A new shot: the plate, with nobody on it yet.
func show_plate(id: String) -> void:
	plate_id = id
	_plate.texture = load(plate_path(id)) as Texture2D
	for who: StringName in actors:
		actors[who].queue_free()
	actors.clear()
	set_faces(null, null)
	visible = true


## Puts [param who] on the stage, feet at [param at].
func place(who: StringName, at: Vector2, animation: StringName) -> AnimatedSprite2D:
	var sprite := AnimatedSprite2D.new()
	sprite.name = String(who).to_pascal_case()
	sprite.sprite_frames = load(FRAMES[who]) as SpriteFrames
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.scale = Vector2.ONE * MapScale.CHARACTER
	sprite.position = at
	sprite.offset = Vector2(0, -32)
	_cast.add_child(sprite)
	actors[who] = sprite
	pose(who, animation)
	return sprite


## Turns or poses somebody already on stage. [param mirrored] flips the art.
func pose(who: StringName, animation: StringName, mirrored: bool = false) -> void:
	var sprite: AnimatedSprite2D = actors.get(who)
	if sprite == null or not sprite.sprite_frames.has_animation(animation):
		return
	sprite.flip_h = mirrored
	sprite.play(animation)


## Walks [param who] to [param to], then stands them facing as they went.
func walk(who: StringName, to: Vector2, facing: StringName = &"e") -> void:
	var sprite: AnimatedSprite2D = actors.get(who)
	if sprite == null:
		return
	pose(who, StringName("walk_%s" % facing))
	var tween: Tween = sprite.create_tween()
	tween.tween_property(sprite, ^"position", to, sprite.position.distance_to(to) / WALK_SPEED)
	tween.tween_callback(pose.bind(who, StringName("idle_%s" % facing)))


## The four of them on the left of the gantry, Volkov on the right.
func settlement(sergio: Texture2D, volkov: Texture2D) -> void:
	show_plate("settlement")
	place(&"tina", Vector2(150, 292), &"idle_e")
	place(&"darius", Vector2(188, 322), &"idle_e")
	place(&"alex", Vector2(232, 290), &"idle_e")
	place(&"player", Vector2(276, 316), &"idle_e")
	place(&"volkov", Vector2(430, 312), &"idle_w")
	set_faces(sergio, volkov)


## Whoever landed the last hit is standing there; Sergio gets his moment
## whoever it was. Volkov is out of frame: his fate is James's to decide.
func aftermath(finisher: StringName, sergio: Texture2D) -> void:
	show_plate("aftermath")
	if finisher != &"" and finisher != &"player":
		place(finisher, Vector2(392, 296), &"idle_w")
		place(&"player", Vector2(-30, 312), &"idle_e")
		walk(&"player", Vector2(300, 308))
	else:
		place(&"player", Vector2(320, 306), &"idle_s")
	set_faces(sergio, null)


## The two brothers at the water (a provisional composition; James hasn't
## settled the final picture).
func last_shot() -> void:
	show_plate("his_fathers_son")
	place(&"player", Vector2(286, 322), &"idle_n")
	place(&"alex", Vector2(352, 322), &"idle_n")


func set_faces(left: Texture2D, right: Texture2D) -> void:
	left_face.texture = left
	left_face.visible = left != null
	right_face.texture = right
	right_face.visible = right != null


func _face(at: Vector2) -> TextureRect:
	var face := TextureRect.new()
	face.position = at
	face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	face.visible = false
	add_child(face)
	return face
