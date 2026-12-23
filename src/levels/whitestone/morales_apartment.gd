class_name MoralesApartment
extends NeighborhoodLevel
## The Morales apartment in 2002, off 14th Avenue (docs/levels/WHITESTONE.md).
## The hall closet and the crucifix are loot containers. The TV has the local
## news on. Once His Father's Hands is unlocked (FathersHandsMemory), walking
## onto the spot in the kitchen where his father stood starts the memory;
## until then nothing happens there and nothing says so.

const TV_DIALOGUE: String = "res://data/dialogue/whitestone_apartment_tv.txt"

@onready var _tv: StoryProp = get_node_or_null(^"%TV") as StoryProp
@onready var _father_spot: StoryZone = get_node_or_null(^"%FatherSpot") as StoryZone

## Set when the memory was started from here (for tests).
var memory_started: bool = false


func _ready() -> void:
	super()
	if _tv != null:
		_tv.used.connect(func(_by: Node2D) -> void:
			if dialogue_box != null and not dialogue_box.is_open():
				dialogue_box.play(DialogueScript.load_file(TV_DIALOGUE)))
	if _father_spot != null:
		_refresh_father_spot()
		# The last requirement can be met in this very room (his story).
		GameState.flag_changed.connect(_on_flag_changed)
		_father_spot.entered.connect(func(_p: Player) -> void: stand_where_he_stood())


func _refresh_father_spot() -> void:
	_father_spot.enabled = FathersHandsMemory.is_available()


func _on_flag_changed(_flag: StringName, _value: Variant) -> void:
	_refresh_father_spot.call_deferred()


func stand_where_he_stood() -> void:
	if memory_started or not FathersHandsMemory.is_available():
		return
	memory_started = true
	FathersHandsMemory.visit(get_tree())
