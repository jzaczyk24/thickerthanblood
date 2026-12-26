extends TestCase
## The painted 2002 apartment and the surrounds behind rooms smaller than the
## screen (docs/ART_REQUEST_ROOMS.md).

const APARTMENT: String = "res://src/levels/whitestone/morales_apartment.tscn"
const SURROUNDED: Dictionary[String, String] = {
	"res://src/levels/bodega/bodega.tscn": "bodega",
	"res://src/levels/clothing_shop/clothing_shop.tscn": "clothing_shop",
	"res://src/levels/whitestone/deli.tscn": "deli",
	"res://src/levels/whitestone/barber_shop.tscn": "barber_shop",
	"res://src/levels/whitestone/electronics_shop.tscn": "electronics_shop",
	APARTMENT: "apartment",
}


func test_every_small_room_has_its_surround_centred_under_it() -> void:
	for path: String in SURROUNDED:
		var level: Node = (load(path) as PackedScene).instantiate()
		var around: Sprite2D = level.get_node(^"Surround")
		var back: Sprite2D = level.get_node(^"RoomArt")
		assert_true(around.z_index < back.z_index, path)
		assert_eq(around.position + around.texture.get_size() / 2.0, back.texture.get_size() / 2.0, path)
		assert_true(around.texture.resource_path.ends_with("surround_%s.png" % SURROUNDED[path]), path)
		level.free()


func test_the_apartment_is_painted_and_keeps_what_you_can_use() -> void:
	var level: Node = (load(APARTMENT) as PackedScene).instantiate()
	scratch.add_child(level)
	assert_true(not (level.get_node(^"Shell") as CanvasItem).visible)
	for block: String in ["KitchenCounter", "KitchenTable", "HallWall"]:
		assert_true(not (level.get_node("World/" + block) as CanvasItem).visible, block)
		assert_true(level.has_node("World/%sArt" % block), block)
	for name_: String in ["TV", "HallCloset", "Crucifix"]:
		var prop: StoryProp = level.get_node("World/" + name_) as StoryProp
		assert_true(prop.art != null and prop.visible, name_)
		assert_true(prop.is_interactive(), "%s can still be used" % name_)
		assert_eq(prop.art_rect.end.y, 0.0, "%s stands on its own point" % name_)
