class_name GantryLab
extends Control
## Development-only Gantry Plaza selector (debug builds: title menu
## "DEV: GANTRY PLAZA", ADR 0021). Pick a reproducible preset (party, gear,
## relationships, bag, seed), the movement to start in and that bar's HP,
## then fight. The same preset and seed with the same commands plays the
## same fight. Nothing touches the saved game. After a fight the lab shows
## the playtest record: phase durations, damage against recovery per heal
## cycle, the longest enemy streak, knockouts by character and unused
## skills.
##
## Up and down choose a row, left and right change it, interact starts the
## fight, cancel goes back to the title.

const FINALE: PackedScene = preload("res://src/levels/gantry/gantry_finale.tscn")
const TITLE_SCENE: String = "res://src/ui/title_screen.tscn"
const PHASES: Array[String] = ["the preset's", "I · Just Business", "II · Collateral Damage", "III · His Father's Son"]
const HEALTH_STEPS: Array[int] = [0, 100, 67, 50, 34, 10]

var presets: Array[GantryPreset] = []
var preset_index: int = 0
## 0: the preset's movement, else movement index + 1.
var phase_pick: int = 0
## Index into [constant HEALTH_STEPS] (0: the preset's).
var health_pick: int = 0
var seed_offset: int = 0
var play_conversation: bool = false
var finale: GantryFinale
var last_report: PackedStringArray = []

var _row: int = 0
var _rows: Array[String] = []
var _list: Label
var _note: Label
var _guard := PressGuard.new()


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	presets = GantrySetup.get_presets()
	var back := ColorRect.new()
	back.color = Color(0.08, 0.09, 0.16)
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	var title := Label.new()
	title.text = "DEV: GANTRY PLAZA (development only)"
	title.position = Vector2(16, 8)
	title.add_theme_font_size_override(&"font_size", 12)
	title.add_theme_color_override(&"font_color", Color(1, 0.88, 0.45))
	add_child(title)
	_list = Label.new()
	_list.position = Vector2(16, 30)
	_list.add_theme_font_size_override(&"font_size", 10)
	add_child(_list)
	_note = Label.new()
	_note.position = Vector2(16, 140)
	_note.size = Vector2(608, 210)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.add_theme_font_size_override(&"font_size", 9)
	_note.add_theme_color_override(&"font_color", Color(0.8, 0.85, 0.95))
	add_child(_note)
	_guard.arm(&"interact")
	_guard.arm(&"cancel")
	_redraw()


func _physics_process(_delta: float) -> void:
	if finale != null:
		return
	if Input.is_action_just_pressed(&"move_down"):
		_row = wrapi(_row + 1, 0, _rows.size())
		_redraw()
	elif Input.is_action_just_pressed(&"move_up"):
		_row = wrapi(_row - 1, 0, _rows.size())
		_redraw()
	elif Input.is_action_just_pressed(&"move_right"):
		step(_row, 1)
	elif Input.is_action_just_pressed(&"move_left"):
		step(_row, -1)
	if _guard.take(&"interact"):
		if _row == _rows.size() - 1:
			start()
		else:
			step(_row, 1)
	elif _guard.take(&"cancel"):
		get_tree().change_scene_to_file.call_deferred(TITLE_SCENE)


func get_rows() -> Array[String]:
	return _rows


func current_preset() -> GantryPreset:
	return presets[preset_index]


## The seed the next fight uses.
func get_seed() -> int:
	return current_preset().seed + seed_offset


## Changes row [param index] by [param amount].
func step(index: int, amount: int) -> void:
	match index:
		0:
			preset_index = wrapi(preset_index + amount, 0, presets.size())
		1:
			phase_pick = wrapi(phase_pick + amount, 0, PHASES.size())
		2:
			health_pick = wrapi(health_pick + amount, 0, HEALTH_STEPS.size())
		3:
			seed_offset += amount
		4:
			play_conversation = not play_conversation
	_redraw()


## Starts the chosen fight. Returns the finale running it.
func start(delay: float = 0.9) -> GantryFinale:
	var fight: GantryPreset = current_preset().duplicate() as GantryPreset
	fight.seed = get_seed()
	finale = FINALE.instantiate() as GantryFinale
	finale.preset = fight
	finale.start_phase = phase_pick - 1
	finale.start_health = HEALTH_STEPS[health_pick] if health_pick > 0 else -1
	finale.skip_dialogue = not play_conversation
	finale.turn_delay = delay
	finale.done.connect(_on_done)
	visible = false
	get_parent().add_child(finale)
	return finale


func _on_done(result: StringName) -> void:
	last_report = describe_report(finale)
	last_report.insert(0, "Last fight: %s (seed %d)." % [String(result).capitalize(), get_seed()])
	MusicManager.stop(0.5)
	finale.queue_free()
	finale = null
	visible = true
	_guard.arm(&"interact")
	_guard.arm(&"cancel")
	_redraw()


## The playtest record of [param from]'s last fight, as lines.
static func describe_report(from: GantryFinale) -> PackedStringArray:
	var lines := PackedStringArray()
	if from == null or from.report.is_empty():
		return lines
	var report: Dictionary = from.report
	for log: Dictionary in report.get("phases", []):
		var cycles: PackedStringArray = []
		for c: Dictionary in log["cycles"]:
			cycles.append("%d dealt/%d back" % [int(c["damage"]), int(c["recovered"])])
		lines.append("%s: %d turns, %d damage, %d recovered, longest streak %d%s" % [log["title"], int(log["turns"]),
				int(log["damage_taken"]), int(log["recovered"]), int(log["longest_streak"]),
				(". Heal cycles: " + ", ".join(cycles)) if not cycles.is_empty() else ""])
	lines.append("Knockouts: %s" % str(report.get("knockouts", {})))
	lines.append("Unused skills: %s" % ", ".join(report.get("unused_skills", PackedStringArray())))
	var mind: Dictionary = report.get("mind", {})
	if not mind.is_empty():
		lines.append("Volkov's mind: %d decisions, avg %d us, max %d us, memory %d (%d seen)" % [mind["decisions"],
				mind["avg_usec"], mind["max_usec"], mind["memory"], mind["seen"]])
		for b: String in (mind["beliefs"] as PackedStringArray).slice(0, 6):
			lines.append("  " + b)
	return lines


func _redraw() -> void:
	var p: GantryPreset = current_preset()
	_rows = [
		"Preset: %s" % p.display_name,
		"Start in: %s" % PHASES[phase_pick],
		"Bar HP: %s" % ("the preset's" if health_pick == 0 else "%d%%" % HEALTH_STEPS[health_pick]),
		"Seed: %d" % get_seed(),
		"Conversation first: %s" % ("yes" if play_conversation else "no"),
		"Start the fight",
	]
	var shown := PackedStringArray()
	for i: int in _rows.size():
		shown.append(("> " if i == _row else "  ") + _rows[i])
	_list.text = "\n".join(shown)
	var note := PackedStringArray([p.description, "Party: %s" % ", ".join(p.members)])
	note.append_array(last_report)
	_note.text = "\n".join(note)
