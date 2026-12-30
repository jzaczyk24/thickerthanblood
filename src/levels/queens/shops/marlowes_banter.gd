extends CanvasLayer
## A short aside over the store PA music. Never takes focus or locks movement.

const NEXT := &"marlowes_next_exchange"
const SOLO := &"marlowes_sergio_heard"
const LINES := [
	[["Darius", "If that flute comes back in, I’m leaving."], ["Sergio", "Hold the door."]],
	[["Sergio", "Who the hell picked this music?"], ["Darius", "Somebody who gets to go home at five."]],
	[["Darius", "They play this all day?"], ["Sergio", "I’ve been here ten seconds and I wanna quit."]],
]
const FACES := {
	"Darius": preload("res://assets/portraits/party/128/darius_2002_disbelief.png"),
	"Sergio": preload("res://assets/portraits/brothers/128/adviser_angry.png"),
}
const LINE_TIME := 2.9

var _remaining: float = 3.0
var _index: int = -1
var _step: int = 0
var _face := TextureRect.new()
var _speaker := Label.new()
var _line := Label.new()


func _ready() -> void:
	name = "MarlowesBanter"
	layer = 24
	visible = false
	process_mode = Node.PROCESS_MODE_PAUSABLE
	var panel := PanelContainer.new()
	panel.position = Vector2(125, 9)
	panel.custom_minimum_size = Vector2(390, 62)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color("201727f2")
	style.border_color = Color("e9aa50")
	style.set_border_width_all(1)
	style.set_content_margin_all(5)
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	panel.add_child(row)
	_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_face.custom_minimum_size = Vector2(52, 52)
	row.add_child(_face)
	var words := VBoxContainer.new()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(words)
	_speaker.add_theme_font_size_override("font_size", 11)
	_speaker.add_theme_color_override("font_color", Color("ffc778"))
	words.add_child(_speaker)
	_line.add_theme_font_size_override("font_size", 13)
	words.add_child(_line)


func _process(delta: float) -> void:
	var room := get_parent() as Level
	if MusicManager.muted or MusicManager.music_volume <= 0.0 or MusicManager.get_current_key() != &"hold_the_door":
		queue_free()
		return
	if not room.player.controls_enabled or room.neighborhood_map.is_open():
		visible = false
		return
	visible = _step > 0
	_remaining -= delta
	if _remaining > 0.0:
		return
	if _step == 0:
		# Only people walking here speak. Never recruit anyone for a line.
		if not GameState.travel.is_present(TravelingParty.SERGIO):
			queue_free()
			return
		if GameState.travel.is_present(&"darius"):
			_index = posmod(int(GameState.get_flag(NEXT, 0)), LINES.size())
		elif GameState.is_flag_set(SOLO):
			queue_free()
			return
	if _step == 2 or (_index < 0 and _step == 1):
		queue_free()
		return
	var line: Array = LINES[_index][_step] if _index >= 0 else LINES[1][0]
	_face.texture = FACES[line[0]]
	_speaker.text = line[0]
	_line.text = line[1]
	visible = true
	_step += 1
	_remaining = LINE_TIME
	if _index < 0:
		GameState.set_flag(SOLO)
	elif _step == 2:
		GameState.set_flag(NEXT, (_index + 1) % LINES.size())
