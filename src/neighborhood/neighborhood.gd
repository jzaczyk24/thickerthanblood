class_name Neighborhood
extends Resource
## One neighborhood's street table (ADR 0027): its maps, streets, bus stops,
## places and where its side stories happen, all in one shared tile frame.
## Written by tools/build_neighborhood.gd from tools/data/*_streets.json; the
## level builders, corner signs and [NeighborhoodMap] all read the same data.
##
## Pure data and lookups: knows nothing about progress. Safe to use from
## [code]-s[/code] tool scripts.

const DIR: String = "res://data/neighborhoods/"
const TILE: float = 32.0
## How far past the curb a corner still counts as being on a street, in tiles.
const CORNER_REACH: float = 4.0

@export var id: StringName = &""
@export var display_name: String = ""
## map id -> {scene, blockout, origin: Vector2i, size: Vector2i}
@export var maps: Dictionary = {}
## Each {id, name, sign, width: float, points: PackedVector2Array}
@export var streets: Array[Dictionary] = []
## Each {map, edge, to, street, span: Vector2i}
@export var seams: Array[Dictionary] = []
## Each {map, cell: Vector2i, side, routes: PackedStringArray, name}
@export var bus_stops: Array[Dictionary] = []
## Each {id, name, kind, map, cell: Vector2i, interior}
@export var places: Array[Dictionary] = []
## Rooms that belong to a place beyond its "interior" (a building of several
## floors): scene path -> place id.
@export var interiors: Dictionary = {}
## Map marks that aren't places: each {kind: "subway", map, cell: Vector2i}.
@export var marks: Array[Dictionary] = []
## Each {quest, stages: {int: {map, cell, area, node}}}
@export var stories: Array[Dictionary] = []
## Where one arrives in the neighborhood from outside it (ADR 0031): each
## {id, name, map, spawn}. The first is the default.
@export var arrivals: Array[Dictionary] = []
## The cue (assets/music/v3/cues.json) a street plays when its own scene
## names none. Empty leaves whatever is playing.
@export var music_cue: StringName = &""
## What lies beyond the built maps, drawn faintly on the neighborhood map and
## used for nothing else: each {kind: "road"|"green", points, verified_2002}
## plus {name, width} for a road and {wooded} for green.
@export var context: Array[Dictionary] = []

static var _cache: Array[Neighborhood] = []


static func get_all() -> Array[Neighborhood]:
	if _cache.is_empty():
		for file: String in DirAccess.get_files_at(DIR):
			var path: String = DIR + file.trim_suffix(".remap")
			if path.ends_with(".tres"):
				_cache.append(load(path) as Neighborhood)
	return _cache


## The neighborhood [param scene_path] belongs to, as a street or as the
## inside of one of its places; null if none.
static func for_level(scene_path: String) -> Neighborhood:
	if scene_path.is_empty():
		return null
	for hood: Neighborhood in get_all():
		if hood.map_id_of(scene_path) != "" or not hood.place_inside(scene_path).is_empty() \
				or not hood.place_of_room(scene_path).is_empty():
			return hood
	return null


## The map id of a street scene, "" for anything else.
func map_id_of(scene_path: String) -> String:
	for map_id: String in maps:
		if maps[map_id]["scene"] == scene_path:
			return map_id
	return ""


func map_id_of_blockout(blockout: String) -> String:
	for map_id: String in maps:
		if maps[map_id]["blockout"] == blockout:
			return map_id
	return ""


## The place whose interior is [param scene_path], or {}.
func place_inside(scene_path: String) -> Dictionary:
	for place: Dictionary in places:
		if place["interior"] == scene_path:
			return place
	return {}


## The place a further room belongs to ([member interiors]), or {}.
func place_of_room(scene_path: String) -> Dictionary:
	if not interiors.has(scene_path):
		return {}
	for place: Dictionary in places:
		if place["id"] == interiors[scene_path]:
			return place
	return {}


func map_origin(map_id: String) -> Vector2:
	return Vector2(maps[map_id]["origin"] as Vector2i)


## A pixel position in one map, in shared tiles.
func to_shared(map_id: String, pixels: Vector2) -> Vector2:
	return map_origin(map_id) + pixels / TILE


## The middle of a table entry's cell (a place, stop or story spot).
func shared_cell(entry: Dictionary) -> Vector2:
	return map_origin(entry["map"]) + Vector2(entry["cell"] as Vector2i) + Vector2(0.5, 0.5)


## Everything built, in shared tiles.
func bounds() -> Rect2:
	var out := Rect2()
	for map_id: String in maps:
		var rect := Rect2(map_origin(map_id), Vector2(maps[map_id]["size"] as Vector2i))
		out = rect if not out.has_area() else out.merge(rect)
	return out


func find_street(street_id: String) -> Dictionary:
	for street: Dictionary in streets:
		if street["id"] == street_id:
			return street
	return {}


## Distance in tiles from [param at] to the street's centre line.
static func distance_to(street: Dictionary, at: Vector2) -> float:
	var best: float = INF
	var points: PackedVector2Array = street["points"]
	for i: int in points.size() - 1:
		best = minf(best, at.distance_to(Geometry2D.get_closest_point_to_segment(at, points[i], points[i + 1])))
	return best


## Streets [param at] stands on or beside, nearest first.
func streets_at(at: Vector2, reach: float = CORNER_REACH) -> Array[Dictionary]:
	var near: Array[Dictionary] = []
	for street: Dictionary in streets:
		if distance_to(street, at) <= float(street["width"]) / 2.0 + reach:
			near.append(street)
	near.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return distance_to(a, at) - float(a["width"]) / 2.0 < distance_to(b, at) - float(b["width"]) / 2.0)
	return near


## True for a street that runs more north-south than east-west near [param at].
static func runs_north_south(street: Dictionary) -> bool:
	var points: PackedVector2Array = street["points"]
	var along: Vector2 = points[points.size() - 1] - points[0]
	return absf(along.y) > absf(along.x)


## Where two streets cross or meet, in shared tiles.
func crossings() -> PackedVector2Array:
	var out := PackedVector2Array()
	for i: int in streets.size():
		for j: int in range(i + 1, streets.size()):
			var a: PackedVector2Array = streets[i]["points"]
			var b: PackedVector2Array = streets[j]["points"]
			for m: int in a.size() - 1:
				for n: int in b.size() - 1:
					var ends: PackedVector2Array = Geometry2D.get_closest_points_between_segments(a[m], a[m + 1], b[n], b[n + 1])
					if ends[0].distance_to(ends[1]) < 2.5 and not Array(out).any(func(p: Vector2) -> bool: return p.distance_to(ends[0]) < 6.0):
						out.append(ends[0])
	return out


## Street ends that stop at the edge of what's built (not at another street).
func boundary_ends() -> PackedVector2Array:
	var out := PackedVector2Array()
	for street: Dictionary in streets:
		var points: PackedVector2Array = street["points"]
		for end: Vector2 in [points[0], points[points.size() - 1]]:
			var joins: bool = streets.any(func(other: Dictionary) -> bool:
				return other["id"] != street["id"] and distance_to(other, end) < 6.0)
			if not joins:
				out.append(end)
	return out


## The flag set the first time the player walks in this neighborhood.
func found_flag() -> StringName:
	return StringName("hood_found_" + String(id))


## The persistent flag holding [param key] about this neighborhood. Saved
## with every other flag, so a neighborhood needs no save code of its own.
func state_flag(key: String) -> StringName:
	return StringName("hood_%s_%s" % [id, key])


## The arrival point [param arrival_id], or the default one; {} if the table
## names none.
func arrival(arrival_id: StringName = &"") -> Dictionary:
	for entry: Dictionary in arrivals:
		if arrival_id == &"" or entry["id"] == String(arrival_id):
			return entry
	return {}


## Whether a place or street can be used now. An entry in the table may name
## a story flag in "requires"; without one it is always open.
static func is_open(entry: Dictionary, flags: Callable) -> bool:
	var requires: String = entry.get("requires", "")
	if requires == "":
		return true
	# A condition ([Requirements]) rather than a bare flag name.
	if requires.contains(":"):
		# Loaded, not named: tool scripts compile this class before the
		# autoloads that [Requirements] reads exist.
		return (load("res://src/world/requirements.gd") as GDScript).call(&"met_one", requires)
	var value: Variant = flags.call(StringName(requires))
	return value != null and str(value) not in ["", "false", "0"]


## The story spot for [param stage] of a quest entry, or {}.
static func story_spot(story: Dictionary, stage: int) -> Dictionary:
	var stages: Dictionary = story["stages"]
	return stages.get(stage, {})
