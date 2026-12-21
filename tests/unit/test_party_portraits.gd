extends TestCase
## Darius and Tina's dialogue portraits (tools/bake_party_portraits.gd), with the
## expression names James gave on 2026-12-18.

const DIR: String = "res://assets/portraits/party/"
const IDS: Array[String] = [
	"darius_1990_neutral", "darius_1990_smirk", "darius_1990_question", "darius_1990_worried",
	"darius_2002_neutral", "darius_2002_grin", "darius_2002_disbelief", "darius_2002_angry",
	"tina_civilian_neutral", "tina_civilian_smirk", "tina_civilian_laugh", "tina_civilian_sad",
	"tina_ems_focused", "tina_ems_command", "tina_ems_reassuring", "tina_ems_exhausted",
]


func test_every_expression_has_both_sizes() -> void:
	for id: String in IDS:
		for size: int in [128, 64]:
			var path: String = DIR + "%d/%s.png" % [size, id]
			assert_true(ResourceLoader.exists(path), path)
			var texture: Texture2D = load(path)
			assert_eq(texture.get_size(), Vector2(size, size), path)


func test_portraits_are_bottom_aligned_and_transparent() -> void:
	for id: String in IDS:
		var image: Image = (load(DIR + "128/%s.png" % id) as Texture2D).get_image()
		assert_eq(image.get_pixel(0, 0).a, 0.0, id + " has a transparent corner")
		var used: Rect2i = image.get_used_rect()
		assert_eq(used.end.y, 128, id + " reaches the bottom edge")


func test_index_lists_every_expression() -> void:
	var index: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIR + "index.json"))
	assert_true(index is Dictionary)
	for id: String in IDS:
		assert_true((index as Dictionary).has(id), id)
	assert_eq((index as Dictionary).size(), IDS.size())


func test_prologue_darius_uses_the_128_set() -> void:
	var box: DialogueBox = (load("res://src/ui/dialogue_box.tscn") as PackedScene).instantiate()
	box.portraits = {"darius": DIR + "128/darius_1990_"}
	tree.root.add_child(box)
	var texture: Texture2D = box.find_portrait("Darius", "question")
	assert_true(texture != null)
	assert_eq(texture.resource_path, DIR + "128/darius_1990_question.png")
	box.free()
