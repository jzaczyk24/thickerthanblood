class_name CombatLab
extends Control
## Development-only combat testing scene (debug builds: title menu
## "DEV: COMBAT LAB"). Pick up to four party members and any mix of enemies,
## then fight with the shared-rule PLACEHOLDER skills. Everyone starts fresh
## each fight; nothing touches the saved game.
##
## Up and down choose a row. Interact toggles a party member, adds an enemy
## or runs the row's action; left and right change an enemy count. Cancel
## goes back to the title.

const COMBAT: PackedScene = preload("res://src/combat/combat_scene.tscn")
const TITLE_SCENE: String = "res://src/ui/title_screen.tscn"
## Party members in slot order. Sergio is the 0.1 street character.
const PARTY: Array[String] = [
	"res://data/characters/player.tres", "res://data/characters/alex.tres",
	"res://data/characters/dee.tres", "res://data/characters/tina.tres",
]
const ENEMIES: Array[String] = [
	"res://data/enemies/placeholder_enemy.tres", "res://data/enemies/dev/punk.tres",
	"res://data/enemies/dev/heavy.tres", "res://data/enemies/dev/quick.tres",
	"res://data/enemies/dev/shot_caller.tres",
]
const SKILL_DIR: String = "res://data/abilities/dev/"
## What the lab's bag holds at the start of every fight: path -> count.
const BAG: Dictionary[String, int] = {
	"res://data/items/pizza_slice.tres": 3, "res://data/items/spark_cola.tres": 3,
	"res://data/items/turbolixr.tres": 1, "res://data/items/dev_revive.tres": 3,
}
const MAX_EACH: int = 3
const MAX_ENEMIES: int = 6

var party_on: Array[bool] = [true, true, false, false]
var enemy_counts: Array[int] = [0, 1, 0, 0, 0]
var allow_escape: bool = true
## Each fight uses this seed, then it goes up by one.
var fight_seed: int = 2002
var combat: CombatScene

var _row: int = 0
var _rows: Array[String] = []
var _party_data: Array[CharacterData] = []
var _enemy_data: Array[CharacterData] = []
var _skills: Array[AbilityData] = []
var _list: VBoxContainer
var _note: Label
var _guard := PressGuard.new()


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	for path: String in PARTY:
		_party_data.append(load(path))
	for path: String in ENEMIES:
		_enemy_data.append(load(path))
	for file: String in DirAccess.get_files_at(SKILL_DIR):
		if file.ends_with(".tres"):
			_skills.append(load(SKILL_DIR + file))
	_build()
	_guard.arm(&"interact")
	_guard.arm(&"cancel")
	_redraw()


func _physics_process(_delta: float) -> void:
	if combat != null:
		return
	if Input.is_action_just_pressed(&"move_down"):
		_row = wrapi(_row + 1, 0, _rows.size())
		_redraw()
	elif Input.is_action_just_pressed(&"move_up"):
		_row = wrapi(_row - 1, 0, _rows.size())
		_redraw()
	elif Input.is_action_just_pressed(&"move_right"):
		_change(1)
	elif Input.is_action_just_pressed(&"move_left"):
		_change(-1)
	if _guard.take(&"interact"):
		activate(_row)
	elif _guard.take(&"cancel"):
		get_tree().change_scene_to_file.call_deferred(TITLE_SCENE)


## What the lab rows say, top to bottom.
func get_rows() -> Array[String]:
	return _rows


## Runs row [param index] as if chosen.
func activate(index: int) -> void:
	_row = index
	var party_rows: int = PARTY.size()
	if index < party_rows:
		party_on[index] = not party_on[index]
		if not party_on.has(true):
			party_on[index] = true
			_note.text = "Somebody has to fight."
	elif index < party_rows + ENEMIES.size():
		_change(1)
		return
	elif index == party_rows + ENEMIES.size():
		allow_escape = not allow_escape
	elif index == party_rows + ENEMIES.size() + 1:
		start_fight()
		return
	else:
		get_tree().change_scene_to_file.call_deferred(TITLE_SCENE)
		return
	_redraw()


## Starts the chosen fight. Returns the combat scene, or null if no enemies.
func start_fight() -> CombatScene:
	var foes: Array[CharacterData] = []
	for i: int in ENEMIES.size():
		for n: int in enemy_counts[i]:
			foes.append(_enemy_data[i])
	if foes.is_empty():
		_note.text = "Add at least one enemy."
		return null
	var members: Array[CharacterState] = []
	for i: int in PARTY.size():
		if party_on[i]:
			members.append(CharacterState.new(_with_lab_skills(_party_data[i])))
	var bag := Inventory.new()
	for path: String in BAG:
		for n: int in BAG[path]:
			bag.add(load(path))
	var rng := RandomNumberGenerator.new()
	rng.seed = fight_seed
	combat = COMBAT.instantiate() as CombatScene
	combat.setup(foes, members[0], bag, rng)
	var allies: Array[CharacterState] = []
	allies.assign(members.slice(1))
	combat.setup_party(allies, allow_escape)
	combat.finished.connect(_on_finished)
	visible = false
	get_parent().add_child(combat)
	return combat


func _on_finished(outcome: Battle.Outcome) -> void:
	_note.text = "Last fight (seed %d): %s in %d turns." % [fight_seed,
			String(Battle.Outcome.keys()[outcome]).capitalize(), combat.battle.turn_count]
	fight_seed += 1
	combat.queue_free()
	combat = null
	visible = true
	_guard.arm(&"interact")
	_guard.arm(&"cancel")
	_redraw()


## A copy of [param data] that knows every shared-rule PLACEHOLDER skill.
func _with_lab_skills(data: CharacterData) -> CharacterData:
	var copy: CharacterData = data.duplicate() as CharacterData
	copy.skills = _skills.duplicate()
	return copy


func _change(step: int) -> void:
	var i: int = _row - PARTY.size()
	if i < 0 or i >= ENEMIES.size():
		return
	var total: int = 0
	for count: int in enemy_counts:
		total += count
	var wanted: int = clampi(enemy_counts[i] + step, 0, MAX_EACH)
	if wanted > enemy_counts[i] and total >= MAX_ENEMIES:
		_note.text = "At most %d enemies." % MAX_ENEMIES
		return
	if step > 0 and enemy_counts[i] == MAX_EACH:
		wanted = 0
	enemy_counts[i] = wanted
	_redraw()


func _redraw() -> void:
	_rows.clear()
	for i: int in PARTY.size():
		var s: StatBlock = _party_data[i].base_stats
		_rows.append("[%s] %-8s HP %d SP %d STR %d VIT %d SPD %d TEC %d LCK %d" % ["x" if party_on[i] else " ",
				_party_data[i].display_name, s.max_health, s.max_stamina,
				s.attack, s.defense, s.speed, s.technique, s.luck])
	for i: int in ENEMIES.size():
		var s: StatBlock = _enemy_data[i].base_stats
		_rows.append("%d x %-26s HP %d SPD %d" % [enemy_counts[i], _enemy_data[i].display_name, s.max_health, s.speed])
	_rows.append("Escape allowed: %s" % ("yes" if allow_escape else "no"))
	_rows.append("START FIGHT (seed %d)" % fight_seed)
	_rows.append("Back to title")
	for child: Node in _list.get_children():
		child.free()
	for i: int in _rows.size():
		var label := Label.new()
		label.add_theme_font_size_override(&"font_size", 10)
		label.add_theme_color_override(&"font_color", Color(1, 0.88, 0.45) if i == _row else Color(0.85, 0.85, 0.9))
		label.text = ("> " if i == _row else "  ") + _rows[i]
		_list.add_child(label)


func _build() -> void:
	var background := ColorRect.new()
	background.color = Color(0.08, 0.09, 0.12)
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var title := Label.new()
	title.text = "DEV: COMBAT LAB  (party, enemies, then Start. Left/right change counts.)"
	title.add_theme_font_size_override(&"font_size", 11)
	title.add_theme_color_override(&"font_color", Color(1, 0.88, 0.45))
	title.position = Vector2(16, 10)
	add_child(title)
	_list = VBoxContainer.new()
	_list.position = Vector2(16, 32)
	_list.add_theme_constant_override(&"separation", 0)
	add_child(_list)
	_note = Label.new()
	_note.position = Vector2(16, 326)
	_note.add_theme_font_size_override(&"font_size", 10)
	_note.add_theme_color_override(&"font_color", Color(0.75, 0.9, 1))
	_note.text = "Everyone knows the PLACEHOLDER shared-rule skills. Bag: slices, colas, Turbolixr, revives."
	add_child(_note)
