class_name EstatePlan
extends RefCounted
## The DiStefano estate in Malba as data: its thirteen places, where the floor
## is in each painting and how they join. Blocking is from the walkthrough
## study (source/art/malba/Malba). tools/build_malba_estate.gd writes the
## scenes from this and [EstateRoom] reads it at run time.
##
## Pure data: safe to use from [code]-s[/code] tool scripts.

const SCENE_DIR: String = "res://src/levels/malba/rooms/"
const ART_DIR: String = "res://assets/environment/malba_estate/"
## The kitchen keeps the prologue's painting.
const KITCHEN_ART: String = "res://assets/pt08/malba_house.png"

## Each {id, prompt, atlas, tile, floor}. [code]atlas[/code] is a sheet of four
## paintings read across then down, with an early (1990), now (2002) and late
## (after Ettore) version. [code]floor[/code] is where his feet may stand.
const ROOMS: Array[Dictionary] = [
	{"id": "gate", "prompt": "Go to the gate", "atlas": "grounds", "tile": 0,
		"floor": [Rect2(90, 301, 530, 49), Rect2(280, 220, 80, 110)]},
	{"id": "driveway", "prompt": "Go to the driveway", "atlas": "grounds", "tile": 1,
		"floor": [Rect2(20, 300, 600, 50), Rect2(180, 279, 270, 55), Rect2(274, 250, 92, 60)]},
	{"id": "garden", "prompt": "Go to the garden", "atlas": "grounds", "tile": 2,
		"floor": [Rect2(300, 145, 40, 200), Rect2(275, 207, 90, 138), Rect2(66, 198, 508, 15)]},
	{"id": "terrace", "prompt": "Go to the terrace", "atlas": "grounds", "tile": 3,
		"floor": [Rect2(60, 282, 555, 65), Rect2(235, 235, 380, 80)]},
	{"id": "foyer", "prompt": "Enter the foyer", "atlas": "main", "tile": 0,
		"floor": [Rect2(45, 247, 550, 98), Rect2(242, 198, 117, 65)]},
	{"id": "office", "prompt": "Enter Ettore's office", "atlas": "main", "tile": 1,
		"floor": [Rect2(28, 257, 584, 88)]},
	{"id": "dining_room", "prompt": "Enter the dining room", "atlas": "main", "tile": 2,
		"floor": [Rect2(28, 227, 584, 118)]},
	{"id": "sitting_room", "prompt": "Enter the sitting room", "atlas": "main", "tile": 3,
		"floor": [Rect2(28, 254, 584, 91)]},
	{"id": "landing", "prompt": "Go to the landing", "atlas": "up", "tile": 0,
		"floor": [Rect2(150, 243, 455, 101), Rect2(82, 230, 520, 30)]},
	{"id": "alex_room", "prompt": "Enter Alex's room", "atlas": "up", "tile": 1,
		"floor": [Rect2(20, 313, 600, 35), Rect2(165, 286, 450, 50), Rect2(238, 249, 155, 65)]},
	{"id": "sergio_room", "prompt": "Enter Sergio's room", "atlas": "up", "tile": 2,
		"floor": [Rect2(20, 323, 600, 25), Rect2(225, 260, 390, 83)]},
	{"id": "primary_bedroom", "prompt": "Enter the primary bedroom", "atlas": "up", "tile": 3,
		"floor": [Rect2(20, 305, 600, 43), Rect2(423, 264, 188, 65)]},
	{"id": "kitchen", "prompt": "Enter the kitchen", "atlas": "", "tile": 0,
		"floor": [Rect2(24, 191, 592, 155)]},
]

## Each [room, spot, way, room, spot, way]: two ends that lead to each other.
## The spot is where one stands at that end; [code]way[/code] is the direction
## walked to leave by it.
const LINKS: Array[Array] = [
	["gate", Vector2(320, 232), Vector2.UP, "driveway", Vector2(320, 340), Vector2.DOWN],
	["driveway", Vector2(320, 257), Vector2.UP, "foyer", Vector2(320, 332), Vector2.DOWN],
	["driveway", Vector2(594, 321), Vector2.RIGHT, "garden", Vector2(320, 328), Vector2.DOWN],
	["garden", Vector2(320, 157), Vector2.UP, "terrace", Vector2(591, 318), Vector2.RIGHT],
	["terrace", Vector2(85, 293), Vector2.LEFT, "kitchen", Vector2(72, 200), Vector2.LEFT],
	["kitchen", Vector2(590, 206), Vector2.RIGHT, "foyer", Vector2(299, 207), Vector2.UP],
	["foyer", Vector2(558, 257), Vector2.UP, "landing", Vector2(166, 323), Vector2.LEFT],
	["foyer", Vector2(64, 279), Vector2.LEFT, "office", Vector2(587, 300), Vector2.RIGHT],
	["foyer", Vector2(573, 327), Vector2.RIGHT, "sitting_room", Vector2(57, 304), Vector2.LEFT],
	["sitting_room", Vector2(587, 303), Vector2.RIGHT, "dining_room", Vector2(52, 296), Vector2.LEFT],
	["dining_room", Vector2(587, 296), Vector2.RIGHT, "kitchen", Vector2(50, 307), Vector2.LEFT],
	["landing", Vector2(97, 237), Vector2.UP, "alex_room", Vector2(320, 337), Vector2.DOWN],
	["landing", Vector2(310, 245), Vector2.UP, "sergio_room", Vector2(320, 337), Vector2.DOWN],
	["landing", Vector2(543, 245), Vector2.UP, "primary_bedroom", Vector2(320, 337), Vector2.DOWN],
]


static func scene(id: String) -> String:
	return SCENE_DIR + id + ".tscn"


static func room(id: String) -> Dictionary:
	for entry: Dictionary in ROOMS:
		if entry["id"] == id:
			return entry
	return {}


## The ways out of [param id]: each {to, spot, way}.
static func ways(id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for link: Array in LINKS:
		for end: int in [0, 3]:
			if link[end] == id:
				out.append({"to": link[3 - end], "spot": link[end + 1], "way": link[end + 2]})
	return out
