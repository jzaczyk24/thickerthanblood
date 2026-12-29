extends RefCounted
## How busy the sidewalks are: the target number of ambient pedestrians near
## the player (brief FL01 section 8). Kept across levels; a development
## session changes it, the game itself plays at Normal.

const PRESETS: Array[Dictionary] = [
	{"id": &"off", "label": "off", "near": 0},
	{"id": &"low", "label": "low", "near": 8},
	{"id": &"normal", "label": "normal", "near": 16},
	{"id": &"high", "label": "high", "near": 28},
]
const DEFAULT: int = 2

static var index: int = DEFAULT


static func reset() -> void:
	index = DEFAULT


static func cycle() -> void:
	index = (index + 1) % PRESETS.size()


static func set_id(id: StringName) -> void:
	for i: int in PRESETS.size():
		if PRESETS[i]["id"] == id:
			index = i


static func target() -> int:
	return int(PRESETS[index]["near"])


static func label() -> String:
	return "%s (%d nearby)" % [PRESETS[index]["label"], target()]
