extends TestCase
## The pizzeria's public name is Jimmy's Pizza (Playtest 05 section 6). The
## internal keys and saved destinations keep their old "freddys" spelling.

const SEARCH: Array[String] = ["res://data", "res://src"]


func test_no_visible_text_still_says_the_old_name() -> void:
	var found := PackedStringArray()
	for dir: String in SEARCH:
		_scan(dir, found)
	assert_eq(found, PackedStringArray(), "files still showing the old name")


func test_map_and_shop_use_the_new_name_and_keep_the_key() -> void:
	var hood: Neighborhood = load("res://data/neighborhoods/whitestone.tres")
	var names := PackedStringArray()
	for place: Dictionary in hood.places:
		if place["id"] == "freddys":
			names.append(String(place["name"]))
	assert_eq(names, PackedStringArray(["Jimmy's Pizza"]))
	var shop: ShopData = load("res://data/shops/pizzeria.tres")
	assert_eq(shop.display_name, "Jimmy's Pizza")
	assert_eq(shop.id, &"pizzeria")


## The old name in any text a player can read: quoted with its apostrophe,
## straight or curly. Ids, paths and node names have none.
func _scan(dir: String, found: PackedStringArray) -> void:
	for sub: String in DirAccess.get_directories_at(dir):
		_scan(dir.path_join(sub), found)
	for file: String in DirAccess.get_files_at(dir):
		if not file.get_extension() in ["txt", "tres", "tscn", "json"]:
			continue
		var text: String = FileAccess.get_file_as_string(dir.path_join(file))
		for line: String in text.split("\n"):
			if file.ends_with(".txt") and line.begins_with("#"):
				continue
			if line.contains("Freddy's") or line.contains("Freddy’s"):
				found.append(dir.path_join(file))
				break
