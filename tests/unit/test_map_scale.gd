extends TestCase
## ADR 0028: people at 1.25x and cars at 1.6x, feet staying on the origin.

const PlayerScene: PackedScene = preload("res://src/actors/player/player.tscn")
const NpcScene: PackedScene = preload("res://src/actors/npc/npc.tscn")
const STREET: String = "res://src/levels/whitestone/14th_ave_east.tscn"


func test_the_agreed_scale() -> void:
	assert_eq(MapScale.CHARACTER, 1.25)
	assert_eq(MapScale.VEHICLE, 1.6)


func test_people_grow_about_their_feet() -> void:
	for scene: PackedScene in [PlayerScene, NpcScene]:
		var actor: Node2D = scene.instantiate()
		scratch.add_child(actor)
		var sprite: AnimatedSprite2D = actor.get_node(^"%Sprite")
		var height: float = sprite.sprite_frames.get_frame_texture(sprite.animation, 0).get_height()
		assert_eq(sprite.scale, Vector2.ONE * MapScale.CHARACTER, actor.name)
		assert_eq(sprite.position, Vector2.ZERO)
		# The frame's bottom edge is still on the actor's origin.
		assert_almost_eq((sprite.offset.y + height / 2.0) * sprite.scale.y, 0.0, 0.001, "feet")
		assert_eq(sprite.texture_filter, CanvasItem.TEXTURE_FILTER_PARENT_NODE, "nearest, from the project")


func test_prompt_sits_above_the_taller_head() -> void:
	var npc: Npc = NpcScene.instantiate()
	scratch.add_child(npc)
	assert_almost_eq(npc.get_prompt_anchor().y, -48.0 * MapScale.CHARACTER, 0.01)


func test_parked_cars_are_drawn_at_vehicle_scale() -> void:
	# The brothers' car is built where it is parked, so park it on this block.
	GameState.reset()
	CarStops.park(CarStops.EAST_STOP)
	var street: Node = (load(STREET) as PackedScene).instantiate()
	scratch.add_child(street)
	for car_name: String in ["DiStefanoCar", "AlarmCar"]:
		var car: Node = street.find_child(car_name, true, false)
		assert_eq((car.get_node(^"Art") as Sprite2D).scale, Vector2.ONE * MapScale.VEHICLE, car_name)
		assert_almost_eq((car.get(&"size") as Vector2).x, 120.0 * MapScale.VEHICLE, 0.01, "footprint to match")
	street.free()
	GameState.reset()
