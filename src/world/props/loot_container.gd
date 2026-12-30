class_name LootContainer
extends StoryProp
## A persistent loot source in the world (docs/QUEENS_DEEP_CUTS.md, "Fell
## Off a Truck"; ADR 0018): a hidden container, a warehouse crate, or a box
## in a parked truck's cargo bay. Interacting hands its contents over once,
## through [method GameStateNode.award_loot], so an emptied box stays empty
## across area transitions, saves and reloads.
##
## With Darius in the party, the first interaction previews the contents and a
## second one commits. A truck owned by the DiStefanos, with Alex present,
## gives nothing: Alex makes Sergio put it back (Achievement: Embezzlement).
## Darius's moving truck and the tenants' belongings are marked [member
## excluded] and never enter the loot pool. An open truck can bring its
## driver back for a fight. Place it as loot_container.tscn.

signal looted(lines: PackedStringArray)

## Persistent id: the flag "looted_" + this. Unique per box.
@export var loot_id: StringName = &""
@export var contents: Array[ItemData] = []
## How many of each entry of [member contents] (default one). A case of
## MiniDisc players counts every player.
@export var counts: Array[int] = []
## A box in a truck's cargo bay.
@export var is_truck: bool = false
## Whose truck: &"distefano" checks ownership with Alex present.
@export var owner_family: StringName = &""
## Out of the loot pool (Darius's moving truck, the tenants' belongings).
@export var excluded: bool = false
## A truck driver who may come back for a confrontation once it's looted.
@export var confrontation: EncounterData
## Percent chance the driver comes back.
@export_range(0, 100) var confrontation_chance: int = 0

const EMBEZZLEMENT_FLAG: StringName = &"achievement_embezzlement"
## Verbatim from docs/QUEENS_DEEP_CUTS.md.
const OWNERSHIP_LINES: String = "ALEX: That’s ours.\nSERGIO: Oh.\nALEX: Put it back.\n"
const TRUCK_BANTER_FLAG: StringName = &"seen_fell_off_a_truck"
const TRUCK_BANTER: String = "ALEX: Did you just steal that?\nDARIUS: Fell off a truck.\nALEX: I watched you climb into the truck.\nDARIUS: And?\n"

## Who's along, for tests and scripted scenes. Empty: the party, plus Alex
## when he's following on the street.
var present_override: Array[StringName] = []
## Rolls the confrontation; seed it in tests.
var rng := RandomNumberGenerator.new()
## The last scene and lines (for tests; shown in the level's dialogue box).
var last_lines: String = ""
var last_notes := PackedStringArray()
var _previewed: bool = false


func _ready() -> void:
	interactive = true
	super()
	used.connect(func(_by: Node2D) -> void: interact())
	_refresh_label()


func is_empty() -> bool:
	return excluded or GameState.is_looted(loot_id)


func is_present(member: StringName) -> bool:
	if not present_override.is_empty():
		return present_override.has(member)
	if GameState.travel.custom:
		return GameState.travel.is_present(member)
	if GameState.party.get_member(member) != null:
		return true
	return member == &"alex" and is_inside_tree() and _has_follower(get_tree().current_scene)


## What's inside, one line per entry: "MiniDisc Player x12".
func describe_contents() -> PackedStringArray:
	var lines := PackedStringArray()
	for i: int in contents.size():
		var count: int = counts[i] if i < counts.size() else 1
		lines.append("%s%s" % [contents[i].display_name, (" x%d" % count) if count > 1 else ""])
	return lines


## One interaction. Returns what was handed over (nothing for a preview, an
## empty box, an excluded one, or the DiStefano truck with Alex present).
func interact() -> PackedStringArray:
	last_notes = PackedStringArray()
	last_lines = ""
	if is_empty():
		last_notes.append("Nothing here.")
		return PackedStringArray()
	if is_truck and owner_family == &"distefano" and is_present(&"alex"):
		GameState.set_flag(EMBEZZLEMENT_FLAG)
		last_notes.append("Achievement unlocked · Embezzlement")
		_play(OWNERSHIP_LINES)
		return PackedStringArray()
	if is_present(&"darius") and not _previewed:
		_previewed = true
		last_notes.append("Preview with Darius · " + ", ".join(describe_contents()) + ". Check again to take it.")
		_say(last_notes)
		return PackedStringArray()
	var found: PackedStringArray = GameState.award_loot(loot_id, contents, counts)
	last_notes = found
	_refresh_label()
	looted.emit(found)
	if is_truck and is_present(&"darius") and is_present(&"alex") and not GameState.is_flag_set(TRUCK_BANTER_FLAG):
		GameState.set_flag(TRUCK_BANTER_FLAG)
		_play(TRUCK_BANTER)
	else:
		_say(found)
	if is_truck and confrontation != null and confrontation_chance > 0 \
			and PartyGate.missing_for_fight(confrontation).is_empty() \
			and rng.randi_range(1, 100) <= confrontation_chance:
		_confront_after_lines()
	return found


func _refresh_label() -> void:
	if label_text == "" and art == null:
		label_text = "PLACEHOLDER truck box" if is_truck else "PLACEHOLDER container"
	if is_empty() and not label_text.ends_with("(empty)"):
		set_label(label_text + " (empty)")


## The driver turns up once the player has read what they took.
func _confront_after_lines() -> void:
	var box: DialogueBox = _dialogue_box()
	if box != null and box.is_open():
		box.closed.connect(_start_confrontation, CONNECT_ONE_SHOT)
	else:
		_start_confrontation()


func _start_confrontation() -> void:
	if not is_inside_tree():
		return
	var level: Level = get_tree().current_scene as Level
	var player: Player = level.player if level != null else null
	var at: Vector2 = player.global_position if player != null else global_position
	var facing: Vector2 = player.facing if player != null else Vector2.DOWN
	GameState.start_encounter(confrontation, at, facing)
	get_tree().change_scene_to_file.call_deferred(GameState.COMBAT_SCENE)


func _play(script_text: String) -> void:
	last_lines = script_text
	var box: DialogueBox = _dialogue_box()
	if box != null:
		box.play(DialogueScript.parse("== start\n" + script_text))


## Notes shown as narration (lines without a speaker).
func _say(notes: PackedStringArray) -> void:
	if notes.is_empty():
		return
	last_lines = "\n".join(notes).replace(":", " ·") + "\n"
	var box: DialogueBox = _dialogue_box()
	if box != null:
		box.play(DialogueScript.parse("== start\n" + last_lines))


func _dialogue_box() -> DialogueBox:
	if not is_inside_tree():
		return null
	var level: Level = get_tree().current_scene as Level
	return level.dialogue_box if level != null else null


static func _has_follower(node: Node) -> bool:
	if node == null:
		return false
	if node is Follower:
		return true
	for child: Node in node.get_children():
		if _has_follower(child):
			return true
	return false
