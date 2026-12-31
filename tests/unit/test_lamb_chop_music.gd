extends TestCase
## The Lamb Chop cues (docs/production/music.md): Imported Goods and Market Price in
## their rooms, White Label reserved until Hot Off the Burner and the car stereo exist.

const DIR: String = "res://assets/music/lamb_chop/"
const RESERVED: String = DIR + "reserved.json"
const OFFICE: String = "res://src/levels/queens/distefano_office.tscn"
const STOREFRONT: String = "res://src/levels/queens/jamaica_storefront.tscn"
const WAREHOUSE: String = "res://src/levels/queens/lic_warehouse.tscn"

var music: MusicManagerNode


func before_each() -> void:
	music = MusicManagerNode.new()
	music.settings_path = ""
	scratch.add_child(music)
	music.set_process(false)


func _level_cue(path: String) -> StringName:
	var level: Level = (load(path) as PackedScene).instantiate() as Level
	var cue: StringName = level.music_cue
	level.free()
	return cue


func _entries(file: String) -> Array:
	return JSON.parse_string(FileAccess.get_file_as_string(DIR + file)) as Array


func test_renders_are_the_approved_files() -> void:
	var entries: Array = _entries("cues.json") + _entries("reserved.json")
	assert_eq(entries.size(), 3)
	for entry: Dictionary in entries:
		var path: String = DIR + str(entry["ogg"])
		assert_eq(FileAccess.get_sha256(path), str(entry["sha256"]), "%s is unchanged" % path)
		var stream: AudioStreamOggVorbis = load(path) as AudioStreamOggVorbis
		assert_true(stream != null, path)
		assert_eq(stream.loop, bool(entry["loop"]), "loop flag of %s" % path)
		var seconds: float = float(entry["frames"]) / float(entry["rate"])
		assert_true(absf(stream.get_length() - seconds) < 0.01, "length of %s" % path)
		if bool(entry["loop"]):
			assert_true(absf(seconds - int(entry["bars"]) * 4.0 * 60.0 / float(entry["bpm"])) < 0.001,
					"%s is a whole number of bars" % path)


func test_assigned_cues_load() -> void:
	assert_eq(music.manifest.get_errors(), PackedStringArray())
	assert_eq(music.manifest.get_cue(&"imported_goods").title, "Imported Goods")
	assert_eq(music.manifest.get_cue(&"market_price").title, "Market Price")


func test_assignments() -> void:
	assert_eq(_level_cue(OFFICE), &"imported_goods")
	assert_eq(_level_cue(STOREFRONT), &"market_price")
	assert_eq(_level_cue(WAREHOUSE), &"eminent_domain", "the LIC warehouse keeps the street's cue")
	assert_eq(_level_cue("res://src/levels/queens/streets/jamaica.tscn"), &"")


func test_rooms_override_the_street_and_restore_it() -> void:
	for pair: Array in [[&"sutphin", &"market_price"], [&"eminent_domain", &"imported_goods"]]:
		assert_true(music.play_area(pair[0]))
		assert_true(music.play_area(pair[1]))
		assert_eq(music.get_current_key(), pair[1], "inside")
		assert_true(music.play_area(pair[0]))
		assert_eq(music.get_current_key(), pair[0], "back outside")


func test_white_label_cannot_be_reached_yet() -> void:
	assert_true(not music.manifest.has_cue(&"white_label"), "not loaded")
	assert_true(not music.manifest.has_cue(30))
	assert_true(not music.play(&"white_label"))
	var reserved := MusicManifest.load_from(RESERVED)
	assert_eq(reserved.get_errors(), PackedStringArray(), "ready for the stereo to load")
	assert_eq(reserved.get_cue(&"white_label").title, "White Label")
	var found: PackedStringArray = []
	_search("res://src", found)
	_search("res://data", found)
	assert_eq(found, PackedStringArray(), "nothing in the game names the reward")


func _search(dir: String, found: PackedStringArray) -> void:
	for sub: String in DirAccess.get_directories_at(dir):
		_search(dir.path_join(sub), found)
	for file: String in DirAccess.get_files_at(dir):
		if file.get_extension() in ["gd", "tscn", "tres", "json", "txt"]:
			var text: String = FileAccess.get_file_as_string(dir.path_join(file))
			if text.contains("&\"white_label\"") or text.contains("lamb_chop/reserved"):
				found.append(dir.path_join(file))
