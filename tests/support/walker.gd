extends RefCounted
## Walks the player somewhere with real movement input, the way a person at
## the keyboard would: plans a route around whatever is solid (the player's
## own collision shape, tested against the level's physics), then holds the
## eight-way move actions from waypoint to waypoint.
##
## Used by tests/support/prologue_walkthrough.gd when [code]walking[/code] is
## on (the full-input QA route, 2026-12-20) instead of placing the player.
## A walk that can't get there is reported, never hidden: [member misses]
## lists every target that no route reached, and the caller decides whether
## to place the player and carry on.
##
## Doors and story zones that aren't the destination are walked around, so
## a route never leaves the room or starts a beat by accident.

## Planning grid, in pixels.
const STEP: float = 8.0
## Close enough to a waypoint to move on to the next.
const NEAR: float = 3.5
## The player's feet circle (player.tscn: radius 10 at (0, -8)), a little
## fattened so routes don't scrape corners.
const FEET_RADIUS: float = 11.0
const FEET_OFFSET: Vector2 = Vector2(0, -8)
## The pushed hand truck rides this far in front (HandTruck.PUSH_DISTANCE).
const CART_REACH: float = 22.0
## Give up on a single waypoint after this many physics frames of no progress.
const STALL_FRAMES: int = 24

var tree: SceneTree
## "from -> to: why" for every walk that didn't arrive.
var misses: PackedStringArray = []
## How far the player walked with real input, in pixels.
var distance_walked: float = 0.0
## Walks the story took over before the goal (a beat started, a door
## opened): the caller's own flow handles what comes next.
var interrupted: int = 0


func _init(scene_tree: SceneTree) -> void:
	tree = scene_tree


## Walks [param player] to [param goal] (feet position). Returns "" when it
## got within [param tolerance] pixels, otherwise why not (also kept in
## [member misses]). Avoids doors and zones that don't contain the start or
## the goal.
func walk_to(player: Player, goal: Vector2, tolerance: float = 8.0) -> String:
	var start: Vector2 = player.global_position
	tolerance = maxf(tolerance, _stride(player) * 1.5)
	if start.distance_to(goal) <= tolerance:
		return ""
	# Story routes name spots by eye; one inside furniture means "as close
	# as you can stand".
	var standable: Vector2 = nearest_free(player, goal)
	if standable != goal:
		tolerance += standable.distance_to(goal)
		goal = standable
	var path: PackedVector2Array = plan(player, start, goal)
	if path.is_empty():
		return _miss("%s -> %s: no route" % [_v(start), _v(goal)])
	var scene: Node = player.get_tree().current_scene
	for attempt: int in 2:
		for waypoint: Vector2 in path:
			if not await _step_to(player, waypoint):
				break
		# Someone may have walked into the way since the route was planned (Dad,
		# crossing the kitchen). Look again once and step round, as a player would.
		if attempt == 1 or not is_instance_valid(player) or not player.is_inside_tree() or tree.current_scene != scene \
				or not player.controls_enabled or player.global_position.distance_to(goal) <= tolerance:
			break
		path = plan(player, player.global_position, goal)
	# Routes stay out of every door and zone but the goal's, so leaving the
	# scene or being stopped by the story means the walk got where it meant to.
	if not is_instance_valid(player) or not player.is_inside_tree() or tree.current_scene != scene:
		interrupted += 1
		return ""
	if not player.controls_enabled:
		interrupted += 1
		return ""
	if player.global_position.distance_to(goal) > tolerance:
		return _miss("%s -> %s: stopped at %s" % [_v(start), _v(goal), _v(player.global_position)])
	return ""


func _miss(reason: String) -> String:
	misses.append(reason)
	return reason


## Turns the player to [param direction] with one short tap, as a player
## would before pressing interact.
func face(player: Player, direction: Vector2) -> void:
	if direction == Vector2.ZERO:
		return
	var actions: Array[StringName] = _actions_for(direction)
	# One frame at normal speed: a sped-up test would turn a tap into a step.
	var scale: float = Engine.time_scale
	Engine.time_scale = 1.0
	for action: StringName in actions:
		Input.action_press(action)
	await tree.physics_frame
	for action: StringName in actions:
		Input.action_release(action)
	await tree.physics_frame
	Engine.time_scale = scale
	await tree.physics_frame


## [param point], or the nearest spot within 32 px where the player's feet
## fit, searched in rings.
func nearest_free(player: Player, point: Vector2) -> Vector2:
	var space: PhysicsDirectSpaceState2D = player.get_world_2d().direct_space_state
	if not _solid_at(space, player, point, false, Vector2.RIGHT):
		return point
	for ring: int in range(1, 9):
		var best: Vector2 = point
		var best_d: float = INF
		for dx: int in range(-ring, ring + 1):
			for dy: int in range(-ring, ring + 1):
				if maxi(absi(dx), absi(dy)) != ring:
					continue
				var p: Vector2 = point + Vector2(dx, dy) * 4.0
				if not _solid_at(space, player, p, false, Vector2.RIGHT) and point.distance_to(p) < best_d:
					best = p
					best_d = point.distance_to(p)
		if best_d < INF:
			return best
	return point


## Grid A* from [param from] to [param to] over cells the player's feet fit
## in. Returns waypoints (simplified), or empty if there's no route.
func plan(player: Player, from: Vector2, to: Vector2) -> PackedVector2Array:
	var space: PhysicsDirectSpaceState2D = player.get_world_2d().direct_space_state
	var avoid: Array[Rect2] = _avoid_rects(player, from, to)
	var origin: Vector2 = from
	var goal_cell := Vector2i(((to - origin) / STEP).round())
	var limit: int = 4000
	var open: Dictionary[Vector2i, float] = {Vector2i.ZERO: 0.0}
	var came: Dictionary[Vector2i, Vector2i] = {}
	var cost: Dictionary[Vector2i, float] = {Vector2i.ZERO: 0.0}
	var blocked: Dictionary[Vector2i, bool] = {}
	var pushing: bool = _is_pushing(player)
	var found: bool = false
	var best: Vector2i = Vector2i.ZERO
	var expanded: int = 0
	while not open.is_empty() and expanded < limit:
		var current: Vector2i = open.keys()[0]
		var current_f: float = open[current]
		for cell: Vector2i in open:
			if open[cell] < current_f:
				current = cell
				current_f = open[cell]
		open.erase(current)
		expanded += 1
		if current == goal_cell:
			found = true
			best = current
			break
		for dx: int in [-1, 0, 1]:
			for dy: int in [-1, 0, 1]:
				if dx == 0 and dy == 0:
					continue
				var next := current + Vector2i(dx, dy)
				var world: Vector2 = origin + Vector2(next) * STEP
				if next != goal_cell and not blocked.has(next):
					blocked[next] = _solid_at(space, player, world, pushing, Vector2(dx, dy)) or _in_any(avoid, world)
				if next != goal_cell and blocked[next]:
					continue
				# No cutting corners between two solid cells.
				if dx != 0 and dy != 0:
					var side_a := current + Vector2i(dx, 0)
					var side_b := current + Vector2i(0, dy)
					for side: Vector2i in [side_a, side_b]:
						if not blocked.has(side):
							blocked[side] = _solid_at(space, player, origin + Vector2(side) * STEP, pushing, Vector2(dx, dy)) \
									or _in_any(avoid, origin + Vector2(side) * STEP)
					if blocked[side_a] or blocked[side_b]:
						continue
				var g: float = cost[current] + (1.4142 if dx != 0 and dy != 0 else 1.0)
				if not cost.has(next) or g < cost[next]:
					cost[next] = g
					came[next] = current
					open[next] = g + Vector2(next - goal_cell).length()
	if not found:
		return PackedVector2Array()
	var cells: Array[Vector2i] = [best]
	while came.has(cells[-1]):
		cells.append(came[cells[-1]])
	cells.reverse()
	var points := PackedVector2Array()
	# Keep only the corners: points where the direction changes.
	for i: int in range(1, cells.size()):
		var is_last: bool = i == cells.size() - 1
		if is_last or (cells[i] - cells[i - 1]) != (cells[i + 1] - cells[i]):
			points.append(origin + Vector2(cells[i]) * STEP)
	if not points.is_empty():
		points[points.size() - 1] = to
	return points


## Pixels the player covers in one physics frame (more under a sped-up
## Engine.time_scale, as the unit tests run).
func _stride(player: Player) -> float:
	return player.move_speed * Engine.time_scale / float(Engine.physics_ticks_per_second)


func _step_to(player: Player, waypoint: Vector2) -> bool:
	var near: float = maxf(NEAR, _stride(player) * 0.6)
	var stall: int = 0
	var held: Array[StringName] = []
	var best: float = INF
	var frames: int = 0
	while frames < 900:
		if not is_instance_valid(player) or not player.is_inside_tree():
			_release(held)
			return false
		if not player.controls_enabled:
			_release(held)
			return false
		var to_go: Vector2 = waypoint - player.global_position
		if to_go.length() <= near:
			break
		var wanted: Array[StringName] = _actions_for(to_go, near * 0.5)
		if wanted != held:
			_release(held)
			for action: StringName in wanted:
				Input.action_press(action)
			held = wanted
		var before: Vector2 = player.global_position
		await tree.physics_frame
		frames += 1
		if not is_instance_valid(player) or not player.is_inside_tree():
			_release(held)
			return false
		distance_walked += before.distance_to(player.global_position)
		var left: float = waypoint.distance_to(player.global_position)
		if left < best - 0.25:
			best = left
			stall = 0
		else:
			stall += 1
			if stall >= STALL_FRAMES:
				break
	_release(held)
	await tree.physics_frame
	return is_instance_valid(player) and player.is_inside_tree() and waypoint.distance_to(player.global_position) <= near * 2.0


func _actions_for(direction: Vector2, dead: float = 0.0) -> Array[StringName]:
	var actions: Array[StringName] = []
	# Snap to eight directions the way the player's own input does.
	var snapped: Vector2 = Direction8.snap(direction)
	if absf(direction.x) <= dead:
		snapped.x = 0.0
	if absf(direction.y) <= dead:
		snapped.y = 0.0
	if snapped.x < -0.1:
		actions.append(&"move_left")
	elif snapped.x > 0.1:
		actions.append(&"move_right")
	if snapped.y < -0.1:
		actions.append(&"move_up")
	elif snapped.y > 0.1:
		actions.append(&"move_down")
	if actions.is_empty():
		actions.append(&"move_right" if direction.x > 0.0 else &"move_left" if direction.x < 0.0 \
				else &"move_down" if direction.y > 0.0 else &"move_up")
	return actions


func _release(actions: Array[StringName]) -> void:
	for action: StringName in actions:
		Input.action_release(action)


func _solid_at(space: PhysicsDirectSpaceState2D, player: Player, feet: Vector2, pushing: bool, heading: Vector2) -> bool:
	var query := PhysicsShapeQueryParameters2D.new()
	var circle := CircleShape2D.new()
	circle.radius = FEET_RADIUS
	query.shape = circle
	query.collision_mask = player.collision_mask
	query.collide_with_bodies = true
	query.collide_with_areas = false
	query.exclude = [player.get_rid()]
	query.transform = Transform2D(0.0, feet + FEET_OFFSET)
	if not space.intersect_shape(query, 1).is_empty():
		return true
	if pushing:
		query.transform = Transform2D(0.0, feet + FEET_OFFSET + heading.normalized() * CART_REACH)
		return not space.intersect_shape(query, 1).is_empty()
	return false


func _is_pushing(player: Player) -> bool:
	for node: Node in player.get_tree().current_scene.find_children("*", "HandTruck", true, false):
		if (node as HandTruck).pusher == player:
			return true
	return false


## Doors and story zones the route must stay out of: every one that doesn't
## contain the start or the goal.
func _avoid_rects(player: Player, start: Vector2, goal: Vector2) -> Array[Rect2]:
	var rects: Array[Rect2] = []
	var scene: Node = player.get_tree().current_scene
	for area: Node in scene.find_children("*", "Area2D", true, false):
		if not (area is Door or area is StoryZone or area is EncounterTrigger):
			continue
		if area is StoryZone and not (area as StoryZone).enabled:
			continue
		for child: Node in area.get_children():
			var shape_node: CollisionShape2D = child as CollisionShape2D
			if shape_node == null or shape_node.shape == null or shape_node.disabled:
				continue
			var local: Rect2 = shape_node.shape.get_rect()
			var rect := Rect2(shape_node.global_position + local.position, local.size).grow(FEET_RADIUS)
			if not rect.has_point(goal) and not rect.has_point(start):
				rects.append(rect)
	return rects


func _in_any(rects: Array[Rect2], point: Vector2) -> bool:
	for rect: Rect2 in rects:
		if rect.has_point(point):
			return true
	return false


func _v(p: Vector2) -> String:
	return "(%d,%d)" % [roundi(p.x), roundi(p.y)]
