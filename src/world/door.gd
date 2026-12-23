class_name Door
extends Area2D
## Walk into it to go to another level, FFVI-style: no button press needed.
##
## Records the destination in [code]GameState[/code] and changes scene; the
## destination [Level] then places the player at [member target_spawn].
## Give it a CollisionShape2D child; keep spawn points outside the shape so
## arriving players don't bounce straight back.

signal used(target_level: String, target_spawn: StringName)
## Walked into while story access is not yet granted.
signal refused

const PROMPT_MARGIN: float = 16.0
const CLOSED_LINE: String = "PLACEHOLDER: It's closed for now."

## Physics layer 2, the player.
const PLAYER_LAYER_BIT: int = 1 << 1

@export_file("*.tscn") var target_level: String = ""
@export var target_spawn: StringName = &""
## Story-dependent access (ADR 0031): while this flag is unset the door
## refuses and says so. Set from the neighborhood table's "requires".
@export var requires_flag: StringName = &""

var _used: bool = false


func _init() -> void:
	collision_layer = 0
	collision_mask = PLAYER_LAYER_BIT
	monitorable = false


func _ready() -> void:
	add_to_group(Player.EXIT_GROUP)
	body_entered.connect(_on_body_entered)


## Shows [param verb] on the contextual prompt when the player faces the door
## from close by, so an entrance reads as one; the button goes in, and
## walking in still does too. The reach is the trigger's, a little larger.
func offer_prompt(verb: String) -> void:
	var shape: CollisionShape2D = null
	for child: Node in get_children():
		if child is CollisionShape2D:
			shape = child
			break
	if shape == null or not shape.shape is RectangleShape2D:
		return
	var prompt := Interactable.new()
	prompt.name = "Prompt"
	prompt.prompt_verb = verb
	var reach := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = (shape.shape as RectangleShape2D).size + Vector2(PROMPT_MARGIN, PROMPT_MARGIN)
	reach.shape = box
	reach.position = shape.position
	prompt.add_child(reach)
	add_child(prompt)
	prompt.interacted.connect(func(_by: Node2D) -> void: use())


## Sends the player through. Runs once per door instance.
func use() -> void:
	if _used or target_level.is_empty():
		return
	if not is_open():
		refused.emit()
		_say_closed()
		return
	_used = true
	GameState.set_location(target_level, target_spawn)
	used.emit(target_level, target_spawn)
	get_tree().change_scene_to_file.call_deferred(target_level)


func is_open() -> bool:
	return requires_flag == &"" or FlagGate.truthy(GameState.get_flag(requires_flag))


func _say_closed() -> void:
	var level: Level = get_tree().current_scene as Level if is_inside_tree() else null
	if level != null and level.dialogue_box != null and not level.dialogue_box.is_open():
		level.dialogue_box.play(DialogueScript.parse("== start\n%s\n" % CLOSED_LINE))


func _on_body_entered(body: Node2D) -> void:
	if body is Player:
		_before_use(body as Player)
		use()


## For doors that carry something over with the player ([StreetSeam]).
func _before_use(_player: Player) -> void:
	pass
