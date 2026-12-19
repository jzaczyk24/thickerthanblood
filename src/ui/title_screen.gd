class_name TitleScreen
extends Control

const ART := preload("res://assets/title/gantry.png")
const TITLE := preload("res://assets/title/cinzel_title.png")
## Debug builds add developer shortcuts past the prologue (see [method choose]).
const OPTIONS: PackedStringArray = ["NEW GAME", "QUIT"]
const DEV_OPTIONS: PackedStringArray = ["DEV: 2002 STREET", "DEV: 2002 KITCHEN", "DEV: COMBAT LAB",
		"DEV: HIS FATHER'S HANDS", "DEV: GANTRY PLAZA"]
const COMBAT_LAB: String = "res://src/debug/combat_lab.tscn"
const GANTRY_LAB: String = "res://src/debug/gantry_lab.tscn"
const PAPER := Color("#ffebcc")
const OXBLOOD := Color("#a51c30")
const GOLD := Color("#ffb36b")
var _selected: int = 0
var _options: PackedStringArray = OPTIONS
var _guard := PressGuard.new()
var _time: float = 0.0


func _ready() -> void:
	if OS.is_debug_build():
		_options = OPTIONS + DEV_OPTIONS
	_guard.arm(&"interact")
	# Across the River, through the music system (MusicConfig.title_cue), so
	# New Game crossfades into the street and a Return to Title cue finishes
	# before it starts.
	MusicManager.play_title()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.55)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	draw_texture_rect(ART, Rect2(Vector2.ZERO, size), false)
	# Small glints confined to the three columns of reflected light.
	for i: int in 54:
		var x: int = [250, 316, 607][i % 3]
		var y := 186 + (i * 17) % 58
		var alpha := maxf(0.0, sin(_time * 2.5 + i * 9.1)) ** 5
		draw_rect(Rect2(x + (i * 13) % 25 - 12, y, 2 + i % 6, 1),
				Color(1, 0.82, 0.53, alpha * 0.7))
	var font := get_theme_default_font()
	draw_string(font, Vector2(43, 46), "Q U E E N S ,   N Y     /     2 0 0 2", 0, -1, 10, GOLD)
	# Cinzel ExtraBold at 2x keeps the lettering and rules aligned at 1280x720.
	draw_texture_rect(TITLE, Rect2(34, 62, 260, 148), false)
	for i: int in _options.size():
		var y := 256 + mini(i, OPTIONS.size()) * 26 + maxi(0, i - OPTIONS.size()) * 18
		var active := i == _selected
		if active:
			var p := Vector2(45 + roundf(sin(_time * 4)), y - 5)
			draw_colored_polygon(PackedVector2Array([p + Vector2(0,-5),
					p + Vector2(7,0), p + Vector2(0,5)]), OXBLOOD)
		draw_string(font, Vector2(62, y), _options[i], 0, -1, 14 if i < OPTIONS.size() else 9,
				PAPER if active else Color("#afaec3"))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		for i: int in OPTIONS.size():
			if Rect2(39, 238 + 26 * i, 112, 25).has_point(event.position):
				if event is InputEventMouseMotion:
					_select(i)
				elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
					choose(i)


func _select(index: int) -> void:
	_selected = index


func _physics_process(_delta: float) -> void:
	if Input.is_action_just_pressed(&"move_down"):
		_select(wrapi(_selected + 1, 0, _options.size()))
	elif Input.is_action_just_pressed(&"move_up"):
		_select(wrapi(_selected - 1, 0, _options.size()))
	if _guard.take(&"interact"):
		choose(_selected)


func get_selected() -> int:
	return _selected


## 0 starts a new game (the 1990 prologue), 1 quits. In debug builds, 2
## skips to the 2002 walkaround on 150th Street, 3 to the 2002 kitchen and
## 4 to the combat lab, 5 to the His Father's Hands memory and 6 to the
## Gantry Plaza lab (phase selector and presets).
func choose(index: int) -> void:
	match index:
		0:
			GameState.reset()
			get_tree().change_scene_to_file.call_deferred(GameState.NEW_GAME_LEVEL)
		1:
			get_tree().quit()
		2:
			GameState.reset()
			get_tree().change_scene_to_file.call_deferred(GameState.FIRST_LEVEL)
		3:
			GameState.reset()
			GameState.set_flag(PrologueScene.STAGE_FLAG, "2002")
			GameState.set_location(PrologueScene.MALBA_HOUSE, &"back_step")
			get_tree().change_scene_to_file.call_deferred(PrologueScene.MALBA_HOUSE)
		4:
			if OS.is_debug_build():
				get_tree().change_scene_to_file.call_deferred(COMBAT_LAB)
		5:
			if OS.is_debug_build():
				GameState.reset()
				DevUnlocks.ready_fathers_hands_memory()
				FathersHandsMemory.visit(get_tree())
		6:
			if OS.is_debug_build():
				get_tree().change_scene_to_file.call_deferred(GANTRY_LAB)
