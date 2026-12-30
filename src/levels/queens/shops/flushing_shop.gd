extends NeighborhoodLevel
## The register uses the normal shop menu. Only the leader can reach it.

const ART: String = "res://assets/environment/flushing/shops/"
const Ped := preload("res://src/world/pedestrians/pedestrian.gd")
const OvertimeKid := preload("res://src/levels/queens/shops/overtime_kid.gd")

@export var shop: ShopData
@export var staff_frames: SpriteFrames
@export var second_shop: ShopData
@export var second_staff: SpriteFrames
@export var features: Array[Dictionary] = []


func _ready() -> void:
	var returning: bool = is_resuming()
	super()
	var floor_art := Sprite2D.new()
	floor_art.name = "RoomArt"
	floor_art.texture = load(ART + String(shop.id) + ".png")
	floor_art.centered = false
	floor_art.z_index = -5
	add_child(floor_art)
	for feature: Dictionary in features:
		var rect: Rect2 = feature["rect"]
		var sprite := Sprite2D.new()
		sprite.texture = load(ART + String(feature["kind"]) + ".png")
		sprite.centered = false
		sprite.position = Vector2(rect.position.x, rect.end.y)
		sprite.offset.y = -sprite.texture.get_height()
		$World.add_child(sprite)
	if shop.id == &"modells":  # Overtime Sports
		_add_kid()
	_add_counter(0, shop, staff_frames, "")
	if second_shop != null:
		_add_counter(1, second_shop, second_staff, "2")
	$World/ExitDoor.offer_prompt("Exit")
	if music_cue == &"hold_the_door" and not returning:
		add_child(preload("res://src/levels/queens/shops/marlowes_banter.gd").new())


func _add_counter(index: int, stock: ShopData, frames: SpriteFrames, suffix: String) -> void:
	var counter: Rect2 = features[index]["rect"]
	var clerk := Ped.new()
	clerk.name = "Clerk" + suffix
	clerk.position = Vector2(counter.get_center().x, counter.position.y + 9)
	$World.add_child(clerk)
	clerk.setup(frames, Vector2.DOWN, false)
	var register := Interactable.new()
	register.name = "Counter" + suffix
	register.prompt_verb = "Shop"
	register.position = Vector2(counter.get_center().x, counter.end.y)
	var reach := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(counter.size.x - 8, 16)
	reach.shape = shape
	register.add_child(reach)
	register.interacted.connect(func(_by: Node2D) -> void: shop_menu.open(stock))
	$World.add_child(register)


func _add_kid() -> void:
	var kid: Interactable = OvertimeKid.new()
	kid.name = "OvertimeKid"
	kid.position = Vector2(194, 224)
	kid.prompt_verb = "Talk"
	var frames: SpriteFrames = load("res://assets/sprites/flushing/point_guard.frames.tres")
	var shopper := Sprite2D.new()
	shopper.texture = frames.get_frame_texture(&"idle_s", 0)
	shopper.offset.y = -shopper.texture.get_height() / 2.0
	kid.add_child(shopper)
	var reach := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 14.0
	reach.shape = shape
	kid.add_child(reach)
	var body := StaticBody2D.new()
	body.collision_layer = 4
	var feet := CollisionShape2D.new()
	var footprint := CircleShape2D.new()
	footprint.radius = 8.0
	feet.shape = footprint
	body.add_child(feet)
	kid.add_child(body)
	kid.interacted.connect(func(_by: Node2D) -> void:
		if not dialogue_box.is_open():
			dialogue_box.play(DialogueScript.load_file("res://data/dialogue/overtime_kid.txt"))
	)
	$World.add_child(kid)
