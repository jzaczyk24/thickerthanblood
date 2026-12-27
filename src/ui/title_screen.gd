class_name TitleScreen
extends Control

const ART := preload("res://assets/title/gantry.png")
const TITLE := preload("res://assets/title/cinzel_title.png")
## Debug builds add developer shortcuts past the prologue (see [method choose]).
const OPTIONS: PackedStringArray = ["NEW GAME", "QUIT"]
## Shown first when a save exists (task 21).
const CONTINUE_OPTION: String = "CONTINUE"
const DEV_OPTIONS: PackedStringArray = ["DEV: 2002 STREET", "DEV: 2002 KITCHEN", "DEV: COMBAT LAB",
		"DEV: HIS FATHER'S HANDS", "DEV: GANTRY PLAZA"]
const COMBAT_LAB: String = "res://src/debug/combat_lab.tscn"
const GANTRY_LAB: String = "res://src/debug/gantry_lab.tscn"
const PAPER := Color("#ffebcc")
const OXBLOOD := Color("#a51c30")
const GOLD := Color("#ffb36b")
## Release rows: baselines and sizes as before (New Game 256, Quit 282).
const RELEASE_TOP: int = 256
const RELEASE_STEP: int = 26
const MAIN_SIZE: int = 14
## Debug rows: everything moves up so all seven fit above the bottom edge.
const DEBUG_TOP: int = 236
const DEBUG_MAIN_STEP: int = 20
const DEBUG_STEP: int = 16
const DEV_SIZE: int = 9
## With a save the Continue row goes above New Game and Quit, which stay
## where they were in release builds. Debug builds shift everything up to
## fit the extra row, with a slightly tighter step.
const DEBUG_SAVE_TOP: int = 228
const DEBUG_SAVE_MAIN_STEP: int = 17
## Left edge of a row's hover and click area, and its width.
const ROW_LEFT: int = 39
const ROW_WIDTH: int = 190
## Shown when there is a save this build can't load (ADR 0044).
const UNREADABLE_NOTE: String = "Your saved game can't be read. A copy will be kept."
var _selected: int = 0
var _options: PackedStringArray = OPTIONS
## The rows that are not developer shortcuts: 2, or 3 with a Continue row.
var _main_count: int = OPTIONS.size()
## What each row does, by row.
var _actions: Array[StringName] = [&"new", &"quit"]
var _guard := PressGuard.new()
var _time: float = 0.0
var _save_unreadable: bool = false


func _ready() -> void:
	_save_unreadable = SaveGame.has_unreadable()
	_build_rows(SaveGame.exists(), OS.is_debug_build())
	_guard.arm(&"interact")
	# Across the River, through the music system (MusicConfig.title_cue), so
	# New Game crossfades into the street and a Return to Title cue finishes
	# before it starts.
	MusicManager.play_title()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.55)


## Lays out the rows: Continue first only if there is a save, developer
## shortcuts last in debug builds.
func _build_rows(has_save: bool, debug: bool) -> void:
	_options = OPTIONS.duplicate()
	_actions = [&"new", &"quit"]
	if has_save:
		_options.insert(0, CONTINUE_OPTION)
		_actions.insert(0, &"continue")
	_main_count = _options.size()
	_selected = 0
	if debug:
		_options.append_array(DEV_OPTIONS)
		_actions.append_array([&"dev_street", &"dev_kitchen", &"dev_lab", &"dev_hands", &"dev_gantry"])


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
	if OS.is_debug_build():
		draw_string(font, Vector2(43, 352), "DEV: map button (M) for neighborhoods", 0, -1, DEV_SIZE, Color(PAPER, 0.6))
	draw_string(font, Vector2(43, 46), "Q U E E N S ,   N Y     /     2 0 0 2", 0, -1, 10, GOLD)
	# Cinzel ExtraBold at 2x keeps the lettering and rules aligned at 1280x720.
	draw_texture_rect(TITLE, Rect2(34, 62, 260, 148), false)
	if _save_unreadable:
		draw_string(font, Vector2(43, 211), UNREADABLE_NOTE, 0, -1, DEV_SIZE, GOLD)
	for i: int in _options.size():
		var row: Dictionary = row_layout(i)
		var y: int = row["baseline"]
		var active := i == _selected
		if active:
			var p := Vector2(45 + roundf(sin(_time * 4)), y - int(row["size"]) / 3)
			draw_colored_polygon(PackedVector2Array([p + Vector2(0,-5),
					p + Vector2(7,0), p + Vector2(0,5)]), OXBLOOD)
		draw_string(font, Vector2(62, y), _options[i], 0, -1, row["size"],
				PAPER if active else Color("#afaec3"))


## Row [param index]'s layout, used for drawing, the cursor, hover and
## clicks alike: {"baseline": int, "size": int (font), "rect": Rect2 (the
## hover and click area, rows touching but never overlapping)}.
func row_layout(index: int) -> Dictionary:
	var debug: bool = _options.size() > _main_count
	var saved: bool = _main_count > OPTIONS.size()
	var main_step: int = RELEASE_STEP
	var top: int = RELEASE_TOP - (RELEASE_STEP if saved else 0)
	if debug:
		main_step = DEBUG_SAVE_MAIN_STEP if saved else DEBUG_MAIN_STEP
		top = DEBUG_SAVE_TOP if saved else DEBUG_TOP
	var main: int = mini(index, _main_count)
	var baseline: int = top + main * main_step + maxi(0, index - _main_count) * DEBUG_STEP
	if index >= _main_count:
		# The first dev row sits a dev step below Quit, not a main step.
		baseline -= main_step - DEBUG_STEP
	var size_: int = MAIN_SIZE if index < _main_count else DEV_SIZE
	var step: int = main_step if index < _main_count else DEBUG_STEP
	var height: float = float(step)
	# Text sits mostly above its baseline: each area ends a little below its
	# baseline and runs one step up, so neighbouring rows touch exactly.
	var bottom: float = baseline + (DEBUG_STEP if debug else RELEASE_STEP) / 4
	return {"baseline": baseline, "size": size_, "rect": Rect2(ROW_LEFT, bottom - height, ROW_WIDTH, height)}


## The row under [param point], or -1.
func row_at(point: Vector2) -> int:
	for i: int in _options.size():
		if (row_layout(i)["rect"] as Rect2).has_point(point):
			return i
	return -1


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		var i: int = row_at(event.position)
		if i < 0:
			return
		if event is InputEventMouseMotion:
			_select(i)
		elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_select(i)
			choose(i)


func _select(index: int) -> void:
	_selected = index


func _physics_process(_delta: float) -> void:
	if Input.is_action_just_pressed(&"move_down"):
		_select(wrapi(_selected + 1, 0, _options.size()))
	elif Input.is_action_just_pressed(&"move_up"):
		_select(wrapi(_selected - 1, 0, _options.size()))
	# The neighborhood picker (ADR 0038) is on the map button, not a row: the
	# debug rows already fill the screen.
	if OS.is_debug_build() and Input.is_action_just_pressed(&"map_open"):
		get_tree().change_scene_to_file.call_deferred(QueensPicker.PATH)
	if _guard.take(&"interact"):
		choose(_selected)


func get_selected() -> int:
	return _selected


## Does what row [param index] says. Without a save: 0 starts a new game (the
## 1990 prologue), 1 quits. With one, a Continue row comes first and the rest
## move down a row. In debug builds the developer shortcuts follow: the 2002
## walkaround on 150th Street, the 2002 kitchen, the combat lab, the His
## Father's Hands memory and the Gantry Plaza lab (phase selector and presets).
func choose(index: int) -> void:
	if index < 0 or index >= _actions.size():
		return
	match _actions[index]:
		&"continue":
			continue_game()
		&"new":
			GameState.reset()
			get_tree().change_scene_to_file.call_deferred(GameState.NEW_GAME_LEVEL)
		&"quit":
			MusicManager.quit_game()
		&"dev_street":
			GameState.reset()
			get_tree().change_scene_to_file.call_deferred(GameState.FIRST_LEVEL)
		&"dev_kitchen":
			GameState.reset()
			GameState.set_flag(PrologueScene.STAGE_FLAG, "2002")
			GameState.set_location(PrologueScene.MALBA_HOUSE, &"back_step")
			get_tree().change_scene_to_file.call_deferred(PrologueScene.MALBA_HOUSE)
		&"dev_lab":
			if OS.is_debug_build():
				get_tree().change_scene_to_file.call_deferred(COMBAT_LAB)
		&"dev_hands":
			if OS.is_debug_build():
				GameState.reset()
				DevUnlocks.ready_fathers_hands_memory()
				FathersHandsMemory.visit(get_tree())
		&"dev_gantry":
			if OS.is_debug_build():
				get_tree().change_scene_to_file.call_deferred(GANTRY_LAB)


## Loads the saved game and walks back into the level where it was saved.
## A save that has gone bad since the menu opened falls back to the plain
## two-row menu.
func continue_game() -> void:
	if not SaveGame.restore(GameState, SaveGame.read()):
		GameState.reset()
		_save_unreadable = SaveGame.has_unreadable()
		_build_rows(false, OS.is_debug_build())
		return
	# The level's own music waits for the cue to finish.
	MusicManager.play_confirmation(MusicManager.config.continue_cue)
	get_tree().change_scene_to_file.call_deferred(GameState.level_path)
