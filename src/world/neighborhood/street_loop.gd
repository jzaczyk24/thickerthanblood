class_name StreetLoop
extends Node2D
## Someone busy with their own small thing on a street (playtest 06: "make
## Whitestone feel occupied"): a delivery, leaves being bagged, a dog at a
## fence. Runs a timed loop of steps, says nothing, stops nobody.
##
## Each loop has a few [member stages]. Walking away and coming back, on the
## same map or through a seam, finds the next one, so a second pass is
## different. The count lives in GameState under the loop's [member id], and
## loops sharing an id are one person in different places: give each an empty
## stage where the other has a full one and they are never in two at once.
## A stage only ever changes off screen; a fight or Continue comes back to the
## one that was showing.

const GROUP: StringName = &"street_loops"
const FLAG_PREFIX: String = "amb_loop_"
## How far off screen the whole loop must be before it changes.
const MARGIN: float = 72.0
const RATE_FPS: float = 3.0
const FEET: float = 9.0
## On a sibling: the loop it belongs to, and the stages it is out in.
const LOOP_ID: StringName = &"loop_id"
const LOOP_STAGES: StringName = &"loop_stages"
## Physics layer 3, where people stand.
const NPC_LAYER_BIT: int = 1 << 2

@export var id: StringName
@export var frames: SpriteFrames
## One array of steps for each stage; an empty one means nobody is here. A step:
## "cels" the frames shown in turn, as "animation:index"; "seconds";
## and optionally "to", an offset from where they started, walked over the
## step; "west" to mirror; "fps"; "hidden", behind a door;
## "sound", played once as the step starts.
@export var stages: Array[Array] = []
## Solid to walk into. For people who stay put.
@export var solid: bool = false
## Seconds into the loop when the street loads.
@export var lead: float = 0.0
## The biggest thing drawn around the feet, for judging "off screen".
@export var extent: Rect2 = Rect2(-40, -88, 80, 96)

var stage: int = 0
## Passes counted when the stage showing was chosen.
var _passes: int = 0
var _home: Vector2
var _time: float = 0.0
var _step: int = -1
var _seen: bool = false
var _sprite: Sprite2D
var _body: StaticBody2D
var _reach: Rect2


func _ready() -> void:
	add_to_group(GROUP)
	_home = position
	_time = lead
	_sprite = Sprite2D.new()
	_sprite.name = "Sprite"
	_sprite.scale = Vector2.ONE * MapScale.CHARACTER
	add_child(_sprite)
	if solid:
		_body = StaticBody2D.new()
		_body.name = "Body"
		_body.collision_layer = NPC_LAYER_BIT
		_body.collision_mask = 0
		var shape := CollisionShape2D.new()
		var circle := CircleShape2D.new()
		circle.radius = FEET
		shape.shape = circle
		shape.position = Vector2(0, -FEET)
		_body.add_child(shape)
		add_child(_body)
	# Every stage's ground, so that a new one can't start in view either.
	_reach = extent
	for steps: Array in stages:
		for step: Dictionary in steps:
			_reach = _reach.merge(Rect2(extent.position + (step.get("to", Vector2.ZERO) as Vector2), extent.size))
	_reach.position += _home
	var level: Level = get_tree().current_scene as Level
	var passes: int = int(GameState.get_flag(flag(), 0))
	# A fight or Continue: the pass that was going on, not the next one.
	if level != null and level.is_resuming():
		passes = maxi(passes - 1, 0)
	_show_stage(passes)


func flag() -> StringName:
	return StringName(FLAG_PREFIX + String(id))


func is_here() -> bool:
	return not stages.is_empty() and not (stages[stage] as Array).is_empty()


## Everything the loop covers in any stage, in level pixels.
func reach() -> Rect2:
	return _reach


func _process(delta: float) -> void:
	_time += delta
	_place()
	_watch(on_screen())


func on_screen() -> bool:
	var view: Rect2 = get_viewport().get_canvas_transform().affine_inverse() * get_viewport_rect()
	return view.grow(MARGIN).intersects(_reach)


## Counts a pass once they are in view, and moves on to the next stage once
## they have gone. An empty spot doesn't count: whoever it is stays where they
## are until they've been passed there.
func _watch(visible_now: bool) -> void:
	if visible_now:
		if is_here() and not _seen:
			_seen = true
			GameState.set_flag(flag(), _passes + 1)
	else:
		_seen = false
		if _passes != int(GameState.get_flag(flag(), 0)):
			_show_stage(int(GameState.get_flag(flag(), 0)))


func _show_stage(passes: int) -> void:
	_passes = passes
	stage = posmod(passes, maxi(stages.size(), 1))
	_step = -1
	visible = is_here()
	if _body != null:
		_body.collision_layer = NPC_LAYER_BIT if visible else 0
	# What they leave lying about, out in some stages and not in others.
	for child: Node in get_parent().get_children():
		if child is CanvasItem and child.has_meta(LOOP_ID) and child.get_meta(LOOP_ID) == id:
			(child as CanvasItem).visible = (child.get_meta(LOOP_STAGES) as Array).has(stage)
	_place()


func _place() -> void:
	if not is_here():
		return
	var steps: Array = stages[stage]
	var total: float = 0.0
	for step: Dictionary in steps:
		total += float(step["seconds"])
	var at: float = fposmod(_time, total)
	var from: Vector2 = (steps[-1] as Dictionary).get("to", Vector2.ZERO)
	for i: int in steps.size():
		var step: Dictionary = steps[i]
		var seconds: float = step["seconds"]
		var to: Vector2 = step.get("to", from)
		if at < seconds or i == steps.size() - 1:
			position = (_home + from.lerp(to, clampf(at / seconds, 0.0, 1.0))).round()
			# A step's rise, for figures drawn with a single walking frame.
			_sprite.position.y = -1.0 if from != to and int(at * 2.0 * RATE_FPS) % 2 == 1 else 0.0
			_draw_cel(step, at)
			if i != _step:
				# Not for the step it loads into: that one began before.
				if _step >= 0 and step.has("sound"):
					StreetSound.play(self, step["sound"])
				_step = i
			return
		at -= seconds
		from = to


func _draw_cel(step: Dictionary, at: float) -> void:
	_sprite.visible = not bool(step.get("hidden", false))
	var cels: Array = step["cels"]
	var cel: PackedStringArray = String(cels[int(at * float(step.get("fps", RATE_FPS))) % cels.size()]).split(":")
	var texture: Texture2D = frames.get_frame_texture(StringName(cel[0]), int(cel[1]))
	_sprite.texture = texture
	_sprite.offset = Vector2(0, -texture.get_height() / 2.0)
	_sprite.flip_h = bool(step.get("west", false))
