class_name FathersHandsMemory
extends PrologueScene
## His Father's Hands, Whitestone, 2002 (docs/STORY_BIBLE.md, "His Father's
## Hands"; COMBAT_DESIGN.md, "Sergio · His Father's Hands"). A separate,
## separately testable sequence in the Morales kitchen, same camera as 1990.
##
## Unlocks when Sergio has finished his personal story, mastered every
## neighborhood discipline (all six training trees, Whitestone through LIC)
## and revisits his childhood home: this scene. Before that, the kitchen is
## only a kitchen. Once:
##
## 1. The player can stand where his father stood, by the stove.
## 2. An ordinary afternoon from years before the stereo: boxing in the
##    living room, his father sat down hard in the armchair, Sergio laughing.
##    Their exchange plays as written. Hold out a hand; the player takes it;
##    halfway up his father pulls Sergio down into the chair with him.
## 3. Back in the kitchen Sergio tries the combination from his father's
##    side: two catches with the right palm; the left moves a couple of
##    inches out of reach. He smiles.
## 4. His Father's Hands is unlocked (GameStateNode.FATHERS_HANDS_FLAG); the
##    next look at Sergio's empty weapon slot says so (ItemMenu).

## Sergio's personal story is finished (set by that story's last beat).
const STORY_FLAG: StringName = &"completed_sergio_personal_story"
## The memory has played.
const SEEN_FLAG: StringName = &"memory_fathers_hands_seen"
const SCENE: String = PROLOGUE_DIR + "fathers_hands_memory.tscn"
## Where his father stood waiting for the coffee in 1990 (morales_house.gd).
## The 2002 Morales apartment on 14th Avenue (tools/build_whitestone.gd).
const APARTMENT_LEVEL: String = "res://src/levels/whitestone/morales_apartment.tscn"
const FATHER_SPOT: Vector2 = Vector2(436, 190)
const MEMORY_WASH: Color = Color(0.79, 0.69, 0.58)
const CATCHES: Array[StringName] = [PalmDrill.RIGHT, PalmDrill.RIGHT, PalmDrill.LEFT]
const MEMORY_PORTRAITS: Dictionary[String, String] = {
	"father": PORTRAITS + "dad_1990_", "sergio": PORTRAITS + "sergio_1990_",
}

@onready var _father: Npc = %Father
@onready var _young_sergio: Npc = %YoungSergio
@onready var _armchair: StoryProp = %Armchair
@onready var _memory_tint: ColorRect = %MemoryTint
@onready var _father_spot: StoryZone = %FatherSpot
@onready var _exit_zone: StoryZone = %ExitZone

## "kitchen", "memory", "catches", "done": where the sequence is (tests).
var phase: String = "kitchen"
var drill: PalmDrill
var _hand_taken: bool = false
var _guard := PressGuard.new()


## Why the memory can't play yet, or "" if it can.
static func why_locked() -> String:
	if GameState.is_flag_set(SEEN_FLAG):
		return "Already remembered."
	if not GameState.is_flag_set(STORY_FLAG):
		return "Finish Sergio's personal story."
	var trees: int = Progression.get_training().size()
	if GameState.progression.neighborhoods_completed() < trees:
		return "Master every neighborhood discipline (%d of %d)." % [
				GameState.progression.neighborhoods_completed(), trees]
	return ""


static func is_available() -> bool:
	return why_locked() == ""


## Goes to the Morales apartment (the revisit). Any caller: a door on the
## Whitestone map, a quest, the developer shortcut.
static func visit(tree: SceneTree) -> void:
	GameState.set_location(SCENE, &"home")
	tree.change_scene_to_file.call_deferred(SCENE)


func _begin() -> void:
	MusicManager.stop(1.0)
	_set_memory_visible(false)
	_father_spot.entered.connect(func(_p: Player) -> void: _stand_where_he_stood())
	_exit_zone.entered.connect(func(_p: Player) -> void: _leave())
	_father_spot.enabled = is_available()
	await fade_in(1.0)
	unlock()


## The kitchen felt bigger when he was sixteen.
func _stand_where_he_stood() -> void:
	if phase != "kitchen" or not is_available() or is_locked():
		return
	_father_spot.enabled = false
	_exit_zone.enabled = false
	lock()
	await walk_player_to(FATHER_SPOT, 60.0, Vector2.LEFT)
	await wait(1.4)
	await fade_out(1.2)
	await _remember()
	await _catches()
	await _unlock_hands()


## An ordinary afternoon from years before the stereo.
func _remember() -> void:
	phase = "memory"
	_set_memory_visible(true)
	player.visible = false
	dialogue_box.portraits = MEMORY_PORTRAITS
	pose(_father, &"seated", false, true)
	pose(_young_sergio, &"seated", true, true)
	await fade_in(1.2)
	await wait(0.8)
	await say(&"start")
	lock()
	# Hold out a hand. Let the player take it.
	pose(_father, &"reach_back")
	var prompt := _prompt("Take his hand.", _father.global_position + Vector2(-40, -80))
	_guard.arm(&"interact")
	while not _hand_taken:
		await get_tree().physics_frame
		if _guard.take(&"interact"):
			take_hand()
	prompt.queue_free()
	# Halfway up, his father pulls Sergio down into the chair with him.
	unpose(_young_sergio)
	var up: Tween = create_tween()
	up.tween_property(_young_sergio, ^"global_position:y", _young_sergio.global_position.y - 10.0, 0.45)
	await up.finished
	await wait(0.25)
	var down: Tween = create_tween()
	down.tween_property(_young_sergio, ^"global_position", _father.global_position + Vector2(14, 4), 0.3)
	await down.finished
	pose(_young_sergio, &"seated", true, true)
	pose(_father, &"seated", false, true)
	PlaceholderSfx.play(self, &"bump", -10.0)
	# Now they're both laughing.
	await wait(2.4)
	await fade_out(1.4)


## Take his hand (the interact press, or a test).
func take_hand() -> void:
	_hand_taken = true


## Back in the kitchen, Sergio tries the combination from his father's side.
func _catches() -> void:
	phase = "catches"
	_set_memory_visible(false)
	dialogue_box.portraits = PORTRAITS_2002
	player.visible = true
	player.global_position = FATHER_SPOT
	player.reset_physics_interpolation()
	player.facing = Vector2.LEFT
	await fade_in(1.0)
	pose(player, &"reach_high", true)
	drill = PalmDrill.make(self, FATHER_SPOT + Vector2(-20, -90), CATCHES)
	await drill.expect(0)
	PlaceholderSfx.play(self, &"tap", -8.0)
	await drill.expect(1)
	PlaceholderSfx.play(self, &"tap", -8.0)
	await drill.expect(2)
	# The left moves a couple of inches out of reach.
	var away: Tween = create_tween()
	away.tween_property(player, ^"global_position:y", FATHER_SPOT.y + 3.0, 0.12)
	await away.finished
	drill.queue_free()
	drill = null
	unpose(player)
	# He smiles.
	await wait(1.2)


func _unlock_hands() -> void:
	phase = "done"
	GameState.set_flag(SEEN_FLAG)
	GameState.set_flag(GameStateNode.FATHERS_HANDS_FLAG)
	_exit_zone.enabled = true
	unlock()


## Out the door, back to the street.
func _leave() -> void:
	if is_locked() or phase == "memory" or phase == "catches":
		return
	# Back to the 2002 apartment's kitchen, where the walk-in started.
	go_to(APARTMENT_LEVEL, &"from_memory", &"", 0.8)


func _set_memory_visible(value: bool) -> void:
	_memory_tint.visible = value
	# The dinette stands in front of the wash, so it takes the colour itself.
	for piece: StringName in [&"Table", &"TableChairLeft", &"TableChairRight"]:
		(world_node(piece) as CanvasItem).modulate = MEMORY_WASH if value else Color.WHITE
	_armchair.set_present(value)
	_father.set_present(value)
	_young_sergio.set_present(value)


func _prompt(text: String, at: Vector2) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override(&"font_size", 8)
	label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	label.add_theme_constant_override(&"outline_size", 3)
	label.position = at
	label.z_index = 30
	add_child(label)
	return label
