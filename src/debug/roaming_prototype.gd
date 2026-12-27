extends Node
## Playtest 06 prototype, NOT a shipping feature: visible groups roaming
## Whitestone's streets that can be walked around. Off unless switched on in
## the development tools menu (which only debug builds have). One opportunity
## per 4 to 6 minutes of active outdoor walking; no rate or balance change is
## approved. Every opportunity, contact, avoided group and XP is logged to
## [constant LOG_PATH] so timed routes can be compared (docs/DEV_TOOLS.md).
##
## A fight here is two of the first street fight's Street Guy, with that
## fight's XP, no money and no items, under a throwaway id.

const NODE_NAME: String = "RoamingPrototype"
const HOOD: String = "res://data/neighborhoods/whitestone.tres"
const TEMPLATE: String = "res://data/encounters/pizzeria_street.tres"
const LOG_PATH: String = "user://roaming_prototype_log.csv"
const DRIVEWAY_MAP: String = "res://src/levels/whitestone/12th_ave_west.tscn"
const QUEST: StringName = &"substory_01_pinche_gato"
## Seconds of active walking between opportunities.
const MIN_INTERVAL: float = 240.0
const MAX_INTERVAL: float = 360.0
const SPAWN_NEAR: float = 220.0
const SPAWN_FAR: float = 280.0
const CONTACT: float = 24.0
const WANDER_SPEED: float = 22.0
## Left this far behind, or this old, and it counts as avoided.
const AVOIDED_DISTANCE: float = 520.0
const LIFETIME: float = 60.0

var rng := RandomNumberGenerator.new()
var route: int = 1
var active_seconds: float = 0.0
var next_at: float = 0.0
## Rows of {route, seconds, event, map, xp}, oldest first.
var events: Array[Dictionary] = []
var log_path: String = LOG_PATH

var group: Node2D
var _heading: Vector2 = Vector2.ZERO
var _age: float = 0.0
var _map: String = ""
var _pending: EncounterData
## A group is out: leaving its map (which frees it) counts as avoided.
var _live: bool = false
var _count: int = 0
var _outdoor: PackedStringArray


func _init() -> void:
	name = NODE_NAME
	rng.randomize()
	var hood: Neighborhood = load(HOOD)
	for entry: Dictionary in hood.maps.values():
		_outdoor.append(String(entry["scene"]))
	schedule()


func schedule() -> void:
	next_at = active_seconds + rng.randf_range(MIN_INTERVAL, MAX_INTERVAL)


## A new timed route: clock and schedule start over, the log keeps both.
func start_route() -> void:
	route += 1
	despawn()
	active_seconds = 0.0
	schedule()


func _physics_process(delta: float) -> void:
	var level: Level = get_tree().current_scene as Level
	if level != null:
		tick(delta, level)


func tick(delta: float, level: Level) -> void:
	if _pending != null:
		_finish_fight(level)
		return
	if _live and (not is_instance_valid(group) or _map != level.scene_file_path):
		_log("avoided", _map)
		despawn()
	if not is_active(level):
		return
	active_seconds += delta
	if group == null:
		if active_seconds >= next_at:
			spawn(level)
		return
	_wander(delta, level.player)


## Only walking outdoors counts: not paused or in a menu, not locked
## (dialogue, shops, staged scenes), and not during the driveway sequence.
func is_active(level: Level) -> bool:
	var player: Player = level.player
	if player == null or get_tree().paused or not _outdoor.has(level.scene_file_path):
		return false
	if not player.controls_enabled or player.scripted_moving or player.velocity == Vector2.ZERO:
		return false
	if level.dialogue_box != null and level.dialogue_box.is_open():
		return false
	if level.scene_file_path == DRIVEWAY_MAP:
		var stage: int = Quests.stage(QUEST)
		return stage < 2 or stage > 5
	return true


## Puts a group on open ground a screen's edge away. False if there's none.
func spawn(level: Level) -> bool:
	var player: Player = level.player
	var ahead: float = player.facing.angle()
	for i: int in 12:
		var angle: float = ahead + rng.randf_range(-PI / 3.0, PI / 3.0) * (1.0 + i / 4.0)
		var at: Vector2 = player.global_position + Vector2.from_angle(angle) * rng.randf_range(SPAWN_NEAR, SPAWN_FAR)
		if not _open(level, at):
			continue
		group = _build()
		level.add_child(group)
		group.global_position = at
		_heading = Vector2.from_angle(rng.randf() * TAU)
		_age = 0.0
		_map = level.scene_file_path
		_live = true
		_log("opportunity", _map)
		return true
	return false


func despawn() -> void:
	if group != null and is_instance_valid(group):
		group.queue_free()
	group = null
	_live = false
	schedule()


func contact(player: Player) -> void:
	_count += 1
	var fight: EncounterData = (load(TEMPLATE) as EncounterData).duplicate()
	# As many as were standing there.
	fight.enemies = [fight.enemies[0], fight.enemies[0]] as Array[CharacterData]
	fight.id = StringName("roaming_prototype_%d" % _count)
	fight.requires_flag = &""
	fight.reward_money = 0
	fight.reward_items = []
	_log("contact", _map)
	despawn()
	_pending = fight
	_start_fight(fight, player)


## The hand-off to combat, apart so tests can replace it.
func _start_fight(fight: EncounterData, player: Player) -> void:
	player.lock_controls(&"encounter")
	GameState.start_encounter(fight, player.global_position, player.facing)
	get_tree().change_scene_to_file.call_deferred(GameState.COMBAT_SCENE)


## Back in a level with the fight over: won pays XP, anything else doesn't.
func _finish_fight(_level: Level) -> void:
	if GameState.encounter != null:
		return
	if GameState.is_flag_set(_pending.get_won_flag()):
		_log("won", _map, _pending.xp_reward)
	else:
		_log("not_won", _map)
	_pending = null
	schedule()


func count(event: String, for_route: int = -1) -> int:
	return events.filter(func(row: Dictionary) -> bool:
		return row["event"] == event and (for_route < 0 or row["route"] == for_route)).size()


func total_xp(for_route: int = -1) -> int:
	var total: int = 0
	for row: Dictionary in events:
		if for_route < 0 or row["route"] == for_route:
			total += int(row["xp"])
	return total


func _wander(delta: float, player: Player) -> void:
	_age += delta
	var next: Vector2 = group.global_position + _heading * WANDER_SPEED * delta
	if _open(get_tree().current_scene as Level, next):
		group.global_position = next
	else:
		_heading = _heading.rotated(PI + rng.randf_range(-0.8, 0.8))
	var away: float = group.global_position.distance_to(player.global_position)
	if away <= CONTACT:
		contact(player)
	elif away > AVOIDED_DISTANCE or _age > LIFETIME:
		_log("avoided", _map)
		despawn()


func _open(level: Level, at: Vector2) -> bool:
	if level == null or level.player == null or not level.player.is_inside_tree():
		return true
	var shape := CircleShape2D.new()
	shape.radius = 14.0
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = Transform2D(0.0, at)
	query.collision_mask = level.player.collision_mask
	query.exclude = [level.player.get_rid()]
	return level.player.get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()


## Two of the street enemy, side by side.
func _build() -> Node2D:
	var node := Node2D.new()
	node.name = "RoamingGroup"
	var foe: CharacterData = (load(TEMPLATE) as EncounterData).enemies[0]
	for x: float in [-16.0, 18.0]:
		var sprite := AnimatedSprite2D.new()
		sprite.sprite_frames = foe.battle_frames
		sprite.animation = &"idle_e"
		sprite.flip_h = x > 0.0
		sprite.offset = Vector2(0, -foe.battle_sprite_height / 2.0)
		sprite.scale = Vector2.ONE * MapScale.CHARACTER
		sprite.position = Vector2(x, 0)
		node.add_child(sprite)
	return node


func _log(event: String, map: String, xp: int = 0) -> void:
	var row: Dictionary = {"route": route, "seconds": snappedf(active_seconds, 0.1), "event": event,
			"map": map.get_file().get_basename(), "xp": xp}
	events.append(row)
	print("[roaming] ", row)
	var fresh: bool = not FileAccess.file_exists(log_path)
	var file := FileAccess.open(log_path, FileAccess.WRITE if fresh else FileAccess.READ_WRITE)
	if file == null:
		return
	if fresh:
		file.store_line("route,active_seconds,event,map,xp")
	file.seek_end()
	file.store_line("%d,%.1f,%s,%s,%d" % [row["route"], row["seconds"], row["event"], row["map"], row["xp"]])
