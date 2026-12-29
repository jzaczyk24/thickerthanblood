class_name FlushingStreet
extends QueensStreet
## Downtown Flushing. The brothers' car waits on Northern Boulevard only when
## they drove: arriving by Q14 leaves it at home. The traffic, the party's room
## at the stop and FL02's street art are set up here.

const PLACEMENT: String = "res://data/flushing/street.json"
const ART: String = "res://assets/environment/flushing/fl02/street/"
const SHELTER: Texture2D = preload("res://assets/environment/flushing/shelter.png")
const AWNINGS: Texture2D = preload("res://assets/environment/flushing/awnings.png")
const OVERTIME: String = "res://src/levels/queens/arcade/overtime_sports.tscn"
const OVERLAY: String = "res://src/dev/flushing_overlay.gd"
## Where the others stand beside the leader on stepping off the bus: east,
## west and further east, clear of one another and the pole.
const BESIDE: Array[Vector2] = [Vector2(52, 0), Vector2(-48, 4), Vector2(104, 0)]

var traffic: TrafficDirector
var layout: Dictionary = {}


func _ready() -> void:
	var resuming: bool = is_resuming()
	var stepped_off: bool = not resuming and GameState.spawn == &"q14" and GameState.level_path == scene_file_path
	var by_ride: bool = BusService.just_arrived
	BusService.just_arrived = false
	# Party 01: Overtime Sports opens on a blockout floor, in development
	# sessions only. Everywhere else the storefront stays closed.
	if DevBuild.enabled() and DevBuild.in_session():
		_open_overtime()
	super()
	var car: StoryProp = get_node_or_null(^"%DiStefanoCar") as StoryProp
	if car != null and GameState.is_flag_set(BusService.BY_BUS_FLAG):
		car.set_present(false)
	# Side by side with all of them showing. A saved spot is left alone.
	if stepped_off and field_party != null:
		player.facing = Vector2.DOWN
		field_party.place(player.global_position, BESIDE)
	layout = JSON.parse_string(FileAccess.get_file_as_string(PLACEMENT))
	_add_street_art()
	_add_shelter()
	_set_up_traffic(by_ride and stepped_off)
	_set_up_crowd()
	if DevBuild.enabled() and DevBuild.in_session():
		var overlay: Node2D = (load(OVERLAY) as GDScript).new() as Node2D
		overlay.name = "Guides"
		overlay.set(&"street", self)
		add_child(overlay)


func _open_overtime() -> void:
	var anchor: Node2D = get_node(^"World/ModellsDoor") as Node2D
	var door := Door.new()
	door.name = "Door_modells"
	door.position = anchor.position
	door.target_level = OVERTIME
	door.target_spawn = &"front"
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(48, 12)
	shape.shape = box
	shape.position = Vector2(0, 6)
	door.add_child(shape)
	$World.add_child(door)
	anchor.free()


## The floor the party takes up, for traffic and anything else to keep off.
func party_feet() -> Array[Rect2]:
	var out: Array[Rect2] = [Rect2(player.global_position + Vector2(-18, -16), Vector2(36, 16))]
	if field_party != null:
		for follower: Follower in field_party.active():
			out.append(Rect2(follower.global_position + Vector2(-18, -16), Vector2(36, 16)))
	return out


## Walkers on the road count too.
func _people_in_the_way() -> Array[Rect2]:
	var out: Array[Rect2] = party_feet()
	for node: Node in $World/Pedestrians.get_children():
		out.append(Rect2((node as Node2D).position + Vector2(-10, -8), Vector2(20, 10)))
	return out


func _set_up_traffic(bus_leaving: bool) -> void:
	traffic = TrafficDirector.new()
	traffic.name = "Traffic"
	traffic.people = _people_in_the_way
	traffic.view_center = func() -> Vector2: return camera.get_screen_center_position()
	$World.add_child(traffic)
	if bus_leaving:
		traffic.stage_bus()


func _set_up_crowd() -> void:
	var crowd: PedestrianDirector = $World/Pedestrians
	crowd.traffic = traffic
	crowd.party = party_feet
	if TrafficDirector.qa_seed != 0:
		crowd.rng.seed = TrafficDirector.qa_seed
	for rect: Array in layout["reserved"]:
		crowd.reserved.append(_rect(rect))
	for rect: Array in layout["keepouts"]:
		crowd.keepouts.append(_rect(rect))
	crowd.crosswalks.assign(layout["crosswalks"])
	for feet: Rect2 in party_feet():
		crowd.reserved.append(feet.grow(24.0))
	crowd.prewarm = true


static func _rect(value: Array) -> Rect2:
	return Rect2(value[0], value[1], value[2], value[3])


func _add_shelter() -> void:
	# The shelter has no body.
	var shelter := Sprite2D.new()
	shelter.name = "RooseveltShelter"
	var supplied: String = ART + "q14_shelter.png"
	shelter.texture = load(supplied) if ResourceLoader.exists(supplied) else SHELTER
	shelter.position = $World/BusStop1.position + Vector2(112, -43)
	shelter.z_index = -1
	$World.add_child(shelter)


## FL02's edge pieces by ID, or a stand-in built from the FL01 art.
func _add_street_art() -> void:
	var holder := Node2D.new()
	holder.name = "StreetPieces"
	holder.z_index = -8
	add_child(holder)
	for piece: Dictionary in layout["pieces"]:
		var node := Node2D.new()
		node.name = String(piece["id"])
		var path: String = ART + String(piece["id"]) + ".png"
		var texture: Texture2D = load(path) if ResourceLoader.exists(path) else null
		# A loose accent is placed by its top left, at its own size.
		var rect: Rect2 = _rect(piece["rect"]) if piece.has("rect") \
				else Rect2(Vector2(piece["at"][0], piece["at"][1]), texture.get_size() if texture != null else Vector2.ZERO)
		node.draw.connect(_draw_piece.bind(node, rect, String(piece["kind"]), texture))
		holder.add_child(node)


func _draw_piece(node: Node2D, rect: Rect2, kind: String, texture: Texture2D) -> void:
	if texture != null:
		node.draw_texture_rect(texture, rect, kind == "edge")
		return
	match kind:
		"wall":
			# Shop sides facing the avenue.
			var y: float = rect.position.y
			var i: int = 0
			while y < rect.end.y:
				var tall: float = minf(192.0, rect.end.y - y)
				node.draw_texture_rect_region(AWNINGS, Rect2(rect.end.x - 96, y, 96, tall),
						Rect2((i % 4) * 96, 0, 96, tall))
				y += tall
				i += 1
		"edge":
			# A parapet, its shadow and the odd vent along the roofs.
			node.draw_rect(Rect2(rect.position, Vector2(rect.size.x, 10)), Color("2a2032"))
			node.draw_rect(Rect2(rect.position + Vector2(0, 10), Vector2(rect.size.x, 6)), Color("b59a6a"))
			var x: float = rect.position.x + 40.0
			while x < rect.end.x - 60.0:
				var up: float = 44.0 + float(int(x / 160.0) % 3) * 18.0
				node.draw_rect(Rect2(x, rect.position.y + up, 40, 28), Color("39343f"))
				node.draw_rect(Rect2(x + 3, rect.position.y + up - 3, 34, 24), Color("8a8c95"))
				x += 168.0
