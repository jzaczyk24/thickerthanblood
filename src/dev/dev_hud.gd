extends CanvasLayer
## The development overlays that stay on across level changes: collision,
## interaction and trigger shapes, and performance with the player's
## position. One per run, on the tree's root.

const CollisionView: GDScript = preload("res://src/debug/dev_collision_view.gd")
const NODE_NAME: NodePath = ^"DevHud"

var show_collision: bool = false
var show_triggers: bool = false
var show_stats: bool = false

var _label: Label
var _view: Node2D
var _frames: Array[float] = []


static func get_or_make(tree: SceneTree) -> Node:
	var existing: Node = tree.root.get_node_or_null(NODE_NAME)
	if existing != null:
		return existing
	var hud: CanvasLayer = (load("res://src/dev/dev_hud.gd") as GDScript).new() as CanvasLayer
	hud.name = "DevHud"
	tree.root.add_child(hud)
	return hud


func _init() -> void:
	layer = 80
	process_mode = Node.PROCESS_MODE_ALWAYS
	_label = Label.new()
	_label.position = Vector2(4, 4)
	_label.add_theme_font_size_override(&"font_size", 9)
	_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_label.add_theme_constant_override(&"outline_size", 3)
	add_child(_label)


func _process(delta: float) -> void:
	_label.visible = show_stats and DevBuild.in_session()
	var scene: Node = get_tree().current_scene
	_apply_view(scene)
	if not _label.visible:
		_frames.clear()
		return
	_frames.append(delta * 1000.0)
	if _frames.size() > 120:
		_frames.pop_front()
	var total: float = 0.0
	var worst: float = 0.0
	for ms: float in _frames:
		total += ms
		worst = maxf(worst, ms)
	var text: String = "%d fps   %.1f ms avg   %.1f ms worst   %d nodes" % [Engine.get_frames_per_second(),
			total / _frames.size(), worst, Performance.get_monitor(Performance.OBJECT_NODE_COUNT)]
	var level: Level = scene as Level
	if level != null and level.player != null:
		var at: Vector2 = level.player.global_position
		text += "\n%s   px %d, %d   tile %d, %d" % [level.scene_file_path.get_file().get_basename(),
				at.x, at.y, at.x / 32.0, at.y / 32.0]
		var crowd: Node = level.get_node_or_null(^"World/Pedestrians")
		if crowd != null:
			text += "   %d pedestrians near" % int(crowd.call(&"near_count"))
	_label.text = text


func _apply_view(scene: Node) -> void:
	var want: bool = (show_collision or show_triggers) and DevBuild.in_session() and scene != null
	if not want:
		if is_instance_valid(_view):
			_view.queue_free()
		_view = null
		return
	if not is_instance_valid(_view) or _view.get_parent() != scene:
		_view = CollisionView.new() as Node2D
		_view.set(&"root", scene)
		scene.add_child(_view)
	_view.set(&"bodies", show_collision)
	_view.set(&"areas", show_triggers)
