extends Control
## The finale's storyboard, shot by shot, for review (GP01). Right or
## interact: next. Left: previous. Cancel: back to the selector.

const Select: String = "res://src/dev/dev_select.tscn"
const KIT: String = "res://data/bosses/volkov/volkov_kit.tres"
const PORTRAITS: String = "res://assets/portraits/brothers/128/adviser_neutral.png"
const VOLKOV_FACE: String = "res://assets/portraits/gantry/aliases/volkov_2002_neutral.tres"
const ALEX_FACE: String = "res://assets/portraits/brothers/128/heir_neutral.png"

var index: int = 0
var stage: GantryStage

var _label: Label
var _guard := PressGuard.new()


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var back := ColorRect.new()
	back.color = Color(0.035, 0.055, 0.094)
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	stage = GantryStage.new()
	add_child(stage)
	_label = Label.new()
	_label.position = Vector2(12, 336)
	_label.add_theme_font_size_override(&"font_size", 10)
	_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_label.add_theme_constant_override(&"outline_size", 2)
	add_child(_label)
	_guard.arm(&"interact")
	_guard.arm(&"cancel")
	show_shot(0)


func show_shot(shot: int) -> void:
	index = wrapi(shot, 0, GantryStage.SHOTS.size())
	var data: Dictionary = GantryStage.SHOTS[index]
	var kit: BossKitData = load(KIT) as BossKitData
	match String(data["plate"]):
		"across_the_river":
			stage.show_plate("across_the_river")
		"settlement":
			stage.settlement(load(PORTRAITS), load(VOLKOV_FACE))
		"aftermath":
			stage.aftermath(&"tina", load(PORTRAITS))
		"his_fathers_son":
			stage.last_shot()
		_:
			stage.show_plate(data["plate"])
			_battle_field(int(data["movement"]))
			var beat: int = data["beat"]
			if beat < 0:
				stage.set_faces(load(ALEX_FACE), load(kit.right_frames[5]))
			else:
				stage.set_faces(load(kit.left_frames[beat]), load(kit.right_frames[beat]))
	_label.text = "%02d / %d  %s      Left / Right   Cancel: back" % [index + 1, GantryStage.SHOTS.size(), data["title"]]


## The sides as the fight has them: the party on the right, Volkov left.
func _battle_field(_movement: int) -> void:
	var spots: Array[Vector2] = CombatScene.PARTY_SPOTS
	var party: Array[StringName] = [&"player", &"alex", &"darius", &"tina"]
	for i: int in party.size():
		stage.place(party[i], spots[i] - Vector2(100, 0), &"idle_w")
	stage.place(&"volkov", Vector2(204, 214), &"idle_e")


func _physics_process(_delta: float) -> void:
	if Input.is_action_just_pressed(&"move_right"):
		show_shot(index + 1)
	elif Input.is_action_just_pressed(&"move_left"):
		show_shot(index - 1)
	if _guard.take(&"interact"):
		show_shot(index + 1)
	elif _guard.take(&"cancel"):
		set_physics_process(false)
		get_tree().change_scene_to_file.call_deferred(Select)
