class_name GantryParkPlan
extends RefCounted
## Gantry Plaza State Park's eight one-screen maps (GP01): the walkable floor
## and the doorway pairs, taken from the reference geometry in
## docs/production/GP01 (plaza.gd FLOOR and LINKS). Everything outside the
## floor is solid, so nobody can walk into the East River.

const SIZE := Vector2(640, 360)
const ART: String = "res://assets/environment/gantry/field/"
const SCENE_DIR: String = "res://src/levels/queens/gantry/"
## The approach keeps the old overlook's path, so old saves and the street's
## door still arrive here.
const APPROACH_SCENE: String = "res://src/levels/queens/gantry_plaza.tscn"
const STREET_SCENE: String = "res://src/levels/queens/streets/long_island_city.tscn"
const STREET_SPAWN: StringName = &"gantry_plaza"
const TIMES: Array[StringName] = [&"day", &"sunset", &"night"]

const MAPS: Array[StringName] = [&"approach", &"entrance", &"promenade", &"pier", &"overlook", &"tracks",
		&"plaza", &"arena"]
const NAMES: Dictionary[StringName, String] = {
	&"approach": "49th Avenue", &"entrance": "Park entrance", &"promenade": "Promenade", &"pier": "Fishing pier",
	&"overlook": "Overlook", &"tracks": "Freight tracks", &"plaza": "Twin gantries", &"arena": "Transfer bridge",
}
## Walkable rectangles, level pixels.
const FLOOR: Dictionary[StringName, Array] = {
	&"approach": [Rect2(24, 268, 592, 82), Rect2(154, 214, 332, 72)],
	&"entrance": [Rect2(24, 246, 592, 104), Rect2(267, 191, 106, 70)],
	&"promenade": [Rect2(22, 232, 596, 118)],
	&"pier": [Rect2(241, 180, 158, 165), Rect2(182, 224, 276, 121), Rect2(123, 271, 394, 74), Rect2(78, 315, 484, 30)],
	&"overlook": [Rect2(28, 271, 584, 78), Rect2(124, 251, 395, 39)],
	&"tracks": [Rect2(28, 266, 584, 83), Rect2(156, 216, 328, 63)],
	&"plaza": [Rect2(26, 265, 588, 84)],
	&"arena": [Rect2(32, 271, 576, 78)],
}
## [map, side, map, side]: each pair is one doorway, walked both ways. "top"
## doors sit at the far edge of the path, "bottom" at the near edge.
const LINKS: Array[Array] = [
	[&"approach", &"top", &"entrance", &"bottom"],
	[&"entrance", &"top", &"promenade", &"bottom"],
	[&"entrance", &"right", &"tracks", &"left"],
	[&"promenade", &"left", &"overlook", &"right"],
	[&"promenade", &"top", &"pier", &"bottom"],
	[&"promenade", &"right", &"plaza", &"left"],
	[&"tracks", &"top", &"plaza", &"bottom"],
	[&"plaza", &"right", &"arena", &"left"],
]
## Where the party stands to begin the finale, in the arena.
const CONFRONTATION_SPOT := Vector2(320, 300)


static func scene_of(map: StringName) -> String:
	return APPROACH_SCENE if map == &"approach" else SCENE_DIR + String(map) + ".tscn"


static func map_of(scene_path: String) -> StringName:
	for map: StringName in MAPS:
		if scene_of(map) == scene_path:
			return map
	return &""


static func plate_path(map: StringName, time: StringName) -> String:
	return "%s%s_%s.png" % [ART, time, map]


## Every door out of [param map]: {side, to, to_side}. The approach's bottom
## door goes back to 49th Avenue and is added by the builder.
static func doors_of(map: StringName) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for link: Array in LINKS:
		for i: int in [0, 2]:
			if link[i] == map:
				out.append({"side": link[i + 1], "to": link[2 - i], "to_side": link[3 - i]})
	return out


## The floor rectangle a door on [param side] opens from.
static func edge_of(map: StringName, side: StringName) -> Rect2:
	var best: Rect2 = FLOOR[map][0]
	for rect: Rect2 in FLOOR[map]:
		if side == &"top" and rect.position.y < best.position.y:
			best = rect
	return best


## The walk-in trigger for a door, inside the floor's edge.
static func door_rect(map: StringName, side: StringName) -> Rect2:
	var edge: Rect2 = edge_of(map, side)
	var middle: float = edge.get_center().x
	var main: Rect2 = FLOOR[map][0]
	match side:
		&"top":
			return Rect2(middle - 40.0, edge.position.y, 80.0, 10.0)
		&"bottom":
			# The pier's near edge is its widest step.
			return Rect2(280.0, _bottom(map) - 7.0, 80.0, 7.0)
		&"left":
			return Rect2(main.position.x, main.position.y, 10.0, main.size.y)
	return Rect2(main.end.x - 10.0, main.position.y, 10.0, main.size.y)


static func _bottom(map: StringName) -> float:
	var low: float = 0.0
	for rect: Rect2 in FLOOR[map]:
		low = maxf(low, rect.end.y)
	return low


## Where somebody coming in by the door on [param side] stands, clear of it.
static func arrive_at(map: StringName, side: StringName) -> Vector2:
	var edge: Rect2 = edge_of(map, side)
	var main: Rect2 = FLOOR[map][0]
	var row: float = clampf(main.get_center().y + 14.0, main.position.y + 30.0, _bottom(map) - 14.0)
	match side:
		&"top":
			return Vector2(edge.get_center().x, edge.position.y + 50.0)
		&"bottom":
			return Vector2(320.0, _bottom(map) - 34.0)
		&"left":
			return Vector2(main.position.x + 56.0, row)
	return Vector2(main.end.x - 56.0, row)


static func facing_in(side: StringName) -> Vector2:
	return {&"top": Vector2.DOWN, &"bottom": Vector2.UP, &"left": Vector2.RIGHT, &"right": Vector2.LEFT}[side]


static func spawn_id(from: StringName) -> StringName:
	return StringName("from_%s" % from)


## The solid ground: the screen less the floor, as rectangles.
static func walls_of(map: StringName) -> Array[Rect2]:
	var xs: Array[float] = [0.0, SIZE.x]
	var ys: Array[float] = [0.0, SIZE.y]
	for rect: Rect2 in FLOOR[map]:
		xs.append_array([rect.position.x, rect.end.x])
		ys.append_array([rect.position.y, rect.end.y])
	xs.sort()
	ys.sort()
	var out: Array[Rect2] = []
	for j: int in ys.size() - 1:
		if ys[j + 1] - ys[j] <= 0.0:
			continue
		var run := Rect2()
		for i: int in xs.size() - 1:
			if xs[i + 1] - xs[i] <= 0.0:
				continue
			var cell := Rect2(xs[i], ys[j], xs[i + 1] - xs[i], ys[j + 1] - ys[j])
			if on_floor(map, cell.get_center()):
				if run.has_area():
					out.append(run)
				run = Rect2()
			else:
				run = run.merge(cell) if run.has_area() else cell
		if run.has_area():
			out.append(run)
	return out


static func on_floor(map: StringName, point: Vector2) -> bool:
	return FLOOR[map].any(func(rect: Rect2) -> bool: return rect.has_point(point))
