extends Node2D
## Development guides for Flushing (FL02): lanes, stop lines, reserved ground,
## stair keepouts and counter anchors, with live counts. Off until turned on in
## the Development page. Never in a production export.

static var shown: bool = false


static func toggle() -> void:
	shown = not shown

var street: Node


func _ready() -> void:
	z_index = 50


func _process(_delta: float) -> void:
	visible = shown
	if shown:
		queue_redraw()


func _draw() -> void:
	var traffic: TrafficDirector = street.get(&"traffic")
	var layout: Dictionary = street.get(&"layout")
	var font: Font = ThemeDB.fallback_font
	for lane: Dictionary in traffic.data["lanes"]:
		var from: Vector2 = TrafficDirector.point(lane, float(lane["extent"][0]) * float(lane["dir"]))
		var to: Vector2 = TrafficDirector.point(lane, float(lane["extent"][1]) * float(lane["dir"]))
		draw_line(from, to, Color(0.3, 0.9, 1.0, 0.7), 2.0)
		var stop: Vector2 = TrafficDirector.point(lane, float(lane["stop"]) * float(lane["dir"]))
		var across := Vector2(0, 40) if lane["axis"] == "x" else Vector2(40, 0)
		draw_line(stop - across, stop + across, Color(1.0, 0.3, 0.3), 3.0)
	for rect: Array in layout["reserved"]:
		draw_rect(Rect2(rect[0], rect[1], rect[2], rect[3]), Color(0.4, 1.0, 0.4, 0.8), false, 2.0)
	for rect: Array in layout["keepouts"]:
		draw_rect(Rect2(rect[0], rect[1], rect[2], rect[3]), Color(1.0, 0.8, 0.2, 0.8), false, 2.0)
	var crowd: PedestrianDirector = street.get_node(^"World/Pedestrians")
	var at: Vector2 = (street.get_node(^"World/Player") as Node2D).global_position + Vector2(-300, -140)
	draw_string(font, at, "green %s  cars %d  longest queue %d  driven/walked into %d/%d  overlaps %d  seed %d"
			% [traffic.green, traffic.vehicle_count(), traffic.max_queue, traffic.driven_into,
			traffic.clip_ticks, crowd.overlaps,
			TrafficDirector.qa_seed], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)
