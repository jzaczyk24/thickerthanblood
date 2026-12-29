class_name TitleScreen
extends Control

const ART := preload("res://assets/title/gantry.png")
const TITLE := preload("res://assets/title/cinzel_title.png")
const OPTIONS: PackedStringArray = ["NEW GAME", "QUIT"]
## Shown first when a save exists (task 21).
const CONTINUE_OPTION: String = "CONTINUE"
## Development builds only ([DevBuild]): the slice selector, above Quit.
const SLICES_OPTION: String = "DEVELOPMENT SLICES"
## Loaded by path: production exports leave the file out.
const SLICES_SCENE: String = "res://src/dev/dev_select.tscn"
const PAPER := Color("#ffebcc")
const OXBLOOD := Color("#a51c30")
const GOLD := Color("#ffb36b")
## Row baselines and sizes (New Game 256, Quit 282). With a save the
## Continue row goes above New Game; development builds add one row above
## Quit. Everything moves up to make room.
const TOP: int = 256
const STEP: int = 26
## The first row never climbs into the title lettering.
const HIGHEST: int = 230
const MAIN_SIZE: int = 14
const NOTE_SIZE: int = 9
## Left edge of a row's hover and click area, and its width.
const ROW_LEFT: int = 39
const ROW_WIDTH: int = 190
## Shown when there is a save this build can't load (ADR 0044).
const UNREADABLE_NOTE: String = "Your saved game can't be read. A copy will be kept."
var _selected: int = 0
var _options: PackedStringArray = OPTIONS
## What each row does, by row.
var _actions: Array[StringName] = [&"new", &"quit"]
var _guard := PressGuard.new()
var _time: float = 0.0
var _save_unreadable: bool = false


func _ready() -> void:
	# Back from a slice: the player's own save slot again.
	DevBuild.leave()
	_save_unreadable = SaveGame.has_unreadable()
	_build_rows(SaveGame.exists(), DevBuild.enabled())
	_guard.arm(&"interact")
	# Across the River, through the music system (MusicConfig.title_cue), so
	# New Game crossfades into the street and a Return to Title cue finishes
	# before it starts.
	MusicManager.play_title()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.55)


## Lays out the rows: Continue first only if there is a save, the slice
## selector above Quit in development builds only.
func _build_rows(has_save: bool, development: bool) -> void:
	_options = OPTIONS.duplicate()
	_actions = [&"new", &"quit"]
	if has_save:
		_options.insert(0, CONTINUE_OPTION)
		_actions.insert(0, &"continue")
	if development:
		_options.insert(_options.size() - 1, SLICES_OPTION)
		_actions.insert(_actions.size() - 1, &"slices")
	_selected = 0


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
	if _save_unreadable:
		draw_string(font, Vector2(43, 211), UNREADABLE_NOTE, 0, -1, NOTE_SIZE, GOLD)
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
	var extra: int = _options.size() - OPTIONS.size()
	var baseline: int = maxi(TOP - extra * STEP, HIGHEST) + index * STEP
	# Text sits mostly above its baseline: each area ends a little below its
	# baseline and runs one step up, so neighbouring rows touch exactly.
	var bottom: float = baseline + STEP / 4
	return {"baseline": baseline, "size": MAIN_SIZE, "rect": Rect2(ROW_LEFT, bottom - STEP, ROW_WIDTH, STEP)}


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
	# The neighborhood picker (ADR 0038) is on the map button too.
	if DevBuild.enabled() and Input.is_action_just_pressed(&"map_open"):
		get_tree().change_scene_to_file.call_deferred(QueensPicker.PATH)
	if _guard.take(&"interact"):
		choose(_selected)


func get_selected() -> int:
	return _selected


## Does what row [param index] says: New Game starts the 1990 prologue, Quit
## quits. With a save, a Continue row comes first. Development builds add the
## slice selector.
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
		&"slices":
			if DevBuild.enabled():
				get_tree().change_scene_to_file.call_deferred(SLICES_SCENE)


## Loads the saved game and walks back into the level where it was saved.
## A save that has gone bad since the menu opened falls back to the plain
## two-row menu.
func continue_game() -> void:
	if not SaveGame.restore(GameState, SaveGame.read()):
		GameState.reset()
		_save_unreadable = SaveGame.has_unreadable()
		_build_rows(false, DevBuild.enabled())
		return
	# The level's own music waits for the cue to finish.
	MusicManager.play_confirmation(MusicManager.config.continue_cue)
	get_tree().change_scene_to_file.call_deferred(GameState.level_path)
