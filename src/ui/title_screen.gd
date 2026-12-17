class_name TitleScreen
extends Control

const ART := preload("res://assets/title/gantry.png")
const TYPE := preload("res://assets/title/Anton.ttf")
const THEME := preload("res://music/OGG/10-Across-the-River.ogg")
const OPTIONS: PackedStringArray = ["NEW GAME", "QUIT"]
const PAPER := Color("#ffebcc")
const RED := Color("#ff513e")
const GOLD := Color("#ffb36b")
var _selected: int = 0
var _guard := PressGuard.new()
var _time: float = 0.0


func _ready() -> void:
	_guard.arm(&"interact")
	var player := AudioStreamPlayer.new()
	var cue := THEME.duplicate() as AudioStreamOggVorbis
	cue.loop = true
	player.stream = cue
	player.volume_db = -7.0
	add_child(player)
	player.play()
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
	draw_string(font, Vector2(44, 48), "Q U E E N S ,   N Y     /     2 0 0 2", 0, -1, 10, GOLD)
	_word("THICKER", 111, 60, 200, PAPER)
	draw_rect(Rect2(43, 127, 65, 1), PAPER)
	draw_rect(Rect2(178, 127, 65, 1), PAPER)
	_word("THAN", 135, 18, 50, PAPER, 118)
	_word("BLOOD", 207, 78, 200, RED)
	for i: int in OPTIONS.size():
		var y := 256 + i * 26
		var active := i == _selected
		if active:
			var p := Vector2(45 + roundf(sin(_time * 4)), y - 5)
			draw_colored_polygon(PackedVector2Array([p + Vector2(0,-5),
					p + Vector2(7,0), p + Vector2(0,5)]), RED)
		draw_string(font, Vector2(62, y), OPTIONS[i], 0, -1, 14,
				PAPER if active else Color("#afaec3"))


func _word(word: String, baseline: int, pixels: int, width: int, ink: Color, x: int = 43) -> void:
	var stretch := width / TYPE.get_string_size(word, 0, -1, pixels).x
	draw_set_transform(Vector2(x, baseline), 0, Vector2(stretch, 1))
	draw_string(TYPE, Vector2(1, 3), word, 0, -1, pixels, Color("#100b20"))
	draw_string(TYPE, Vector2.ZERO, word, 0, -1, pixels, ink)
	draw_set_transform(Vector2.ZERO)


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
		_select(wrapi(_selected + 1, 0, OPTIONS.size()))
	elif Input.is_action_just_pressed(&"move_up"):
		_select(wrapi(_selected - 1, 0, OPTIONS.size()))
	if _guard.take(&"interact"):
		choose(_selected)


func get_selected() -> int:
	return _selected


## 0 starts a new game, 1 quits.
func choose(index: int) -> void:
	match index:
		0:
			GameState.reset()
			get_tree().change_scene_to_file.call_deferred(GameState.FIRST_LEVEL)
		1:
			get_tree().quit()
