class_name FieldParty
extends Node
## Shows [member GameState.travel] in a neighborhood level: the controlled
## [Player] wears the leader's look and one [Follower] walks for each of the
## others. The player node, camera, feet and facing never move when the leader
## changes. [Level] adds one wherever the party walks together; story scenes
## stage their own people and have none.

const FOLLOWER: String = "res://src/actors/follower/follower.tscn"
## Sideways offsets for the second and third companion on open ground. The
## first stays in the leader's steps, so two walk as they always have.
const STAGGER: Array[float] = [0.0, 18.0, -18.0]

var level: Level
## In line order. The first is the level's own "World/Alex" node.
var followers: Array[Follower] = []
var _hidden: bool = false
var _spacing: float = 0.0


func setup(for_level: Level, first: Follower) -> void:
	level = for_level
	followers = [first]
	_spacing = first.follow_distance
	var scene: PackedScene = load(FOLLOWER) as PackedScene
	for i: int in range(1, TravelingParty.MAX_TRAVELERS - 1):
		var follower: Follower = scene.instantiate() as Follower
		follower.name = "Companion%d" % (i + 1)
		follower.follow_distance = _spacing * (i + 1)
		follower.stagger = STAGGER[i] if level.player.can_run else 0.0
		follower.ahead = followers.duplicate()
		follower.position = first.position
		first.get_parent().add_child(follower)
		follower.leader = level.player
		followers.append(follower)
	level.player.interacted.connect(_on_interacted)
	level.player.placed.connect(refresh)
	GameState.travel.changed.connect(refresh)
	refresh()


## Dresses everyone from the current order.
func refresh() -> void:
	var here: Array[StringName] = GameState.travel.present()
	_dress(level.player.get_node(^"%Sprite") as DirectionalSprite, here[0])
	for i: int in followers.size():
		var follower: Follower = followers[i]
		var active: bool = i + 1 < here.size()
		var was: bool = follower.process_mode != Node.PROCESS_MODE_DISABLED
		follower.process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED
		follower.visible = active and not _hidden
		if active:
			follower.set_meta(&"member", here[i + 1])
			_dress(follower.get_node(^"%Sprite") as DirectionalSprite, here[i + 1])
			if not was and follower.leader != null:
				follower.snap_behind_leader()


## Companions who are walking here now.
func active() -> Array[Follower]:
	return followers.slice(0, GameState.travel.present().size() - 1)


## Takes the companions off screen for a staged moment, and back.
func set_hidden(value: bool) -> void:
	_hidden = value
	for follower: Follower in followers:
		follower.visible = not value and follower.process_mode != Node.PROCESS_MODE_DISABLED
		if not value:
			follower.snap_behind_leader()


## Stands the companions at [param offsets] from [param from], in order.
func place(from: Vector2, offsets: Array[Vector2]) -> void:
	var line: Array[Follower] = active()
	for i: int in mini(line.size(), offsets.size()):
		line[i].place_at(from + offsets[i])


## Previous and next leader on foot: one press, one switch.
func _physics_process(_delta: float) -> void:
	if level == null or not level.player.controls_enabled or get_tree().paused or GameState.encounter != null:
		return
	if Input.is_action_just_pressed(&"leader_next"):
		GameState.travel.cycle(1)
	elif Input.is_action_just_pressed(&"leader_prev"):
		GameState.travel.cycle(-1)


func _on_interacted(target: Interactable) -> void:
	for follower: Follower in active():
		follower.look_at_point(target.global_position)


func _dress(sprite: DirectionalSprite, id: StringName) -> void:
	var look: SpriteFrames = FieldLooks.frames(id)
	if sprite.sprite_frames == look:
		return
	var heading: StringName = sprite.animation
	var walking: bool = String(heading).begins_with("walk_")
	sprite.sprite_frames = look
	if look.has_animation(heading):
		sprite.play(heading)
		if not walking:
			sprite.frame = 0
