extends TestCase
## The drawn townsfolk, their faces and Pippo (art 05, Playtest 05 section 6).

const ROOMS: Array[String] = [
	"res://src/levels/whitestone/12th_ave_west.tscn", "res://src/levels/whitestone/14th_ave_east.tscn",
	"res://src/levels/whitestone/14th_ave_west.tscn", "res://src/levels/whitestone/150th_street_life.tscn",
	"res://src/levels/whitestone/barber_shop.tscn", "res://src/levels/whitestone/deli.tscn",
	"res://src/levels/whitestone/electronics_shop.tscn", "res://src/levels/bodega/bodega.tscn",
	"res://src/levels/clothing_shop/clothing_shop.tscn", "res://src/levels/pizzeria/pizzeria.tscn",
]


func test_every_whitestone_townsperson_wears_a_drawn_figure() -> void:
	var drawn: int = 0
	for path: String in ROOMS:
		var level: Node = (load(path) as PackedScene).instantiate()
		for node: Node in level.find_children("*", "StaticBody2D", true, false):
			var npc: Npc = node as Npc
			if npc == null or npc.name in ["StickKid", "Goalie", "PersonalStory"]:
				continue
			var from: String = npc.frames.resource_path if npc.frames != null else ""
			assert_true(from.begins_with("res://assets/characters/townsfolk/") or from.begins_with("res://assets/sprites/pt06/"),
					"%s in %s" % [npc.name, path.get_file()])
			drawn += 1
		level.free()
	assert_eq(drawn, 26, "people drawn")


## Townsfolk are only drawn facing the ways they use: any other facing still
## shows a figure.
func test_a_facing_that_was_not_drawn_falls_back_to_the_nearest() -> void:
	var sprite := DirectionalSprite.new()
	sprite.sprite_frames = load("res://assets/characters/townsfolk/driveway_man_1_frames.tres")
	scratch.add_child(sprite)
	sprite.show_state(Direction8.NORTH, false)
	assert_eq(sprite.animation, &"idle_w")
	sprite.show_state(Direction8.EAST, true)
	assert_eq(sprite.animation, &"idle_s")


func test_everyone_with_a_face_file_is_listed_and_found() -> void:
	for file: String in DialoguePortraits.CONVERSATIONS:
		if file.begins_with("queens_"):
			continue
		var cast: Dictionary = DialoguePortraits.CONVERSATIONS[file]
		for actor: String in cast.values():
			assert_true(ResourceLoader.exists(DialoguePortraits.NPC_DIR + actor + "_neutral.png"), actor)
	assert_true(ResourceLoader.exists(PrologueScene.PORTRAITS_1990["kid"] + "neutral.png"), "the hockey kid")


func test_the_summit_brings_its_own_chairs() -> void:
	var level: Node = (load("res://src/levels/whitestone/14th_ave_east.tscn") as PackedScene).instantiate()
	for i: int in 3:
		assert_true(not (level.find_child("LawnChair%d" % (i + 1), true, false) as CanvasItem).visible)
	level.free()


func test_pippo_shows_one_cell_and_reacts() -> void:
	var box := (load("res://src/ui/dialogue_box.tscn") as PackedScene).instantiate() as DialogueBox
	scratch.add_child(box)
	var pet := Pet.new()
	pet.dialogue_box = box
	var art := PippoArt.new()
	art.loop = PackedStringArray(["crouch"])
	pet.add_child(art)
	scratch.add_child(pet)
	await physics_frames(2)
	assert_eq(pet.sprite.texture.get_size(), Vector2(32, 24), "one region of the sheet")
	assert_eq(art.current_state(), "crouch")
	box.sound_raised.emit(&"hiss")
	assert_eq(art.current_state(), "hiss")
	box.event_raised.emit(&"use_can_of_tuna")
	assert_eq(art.current_state(), "approach1")
	box.closed.emit()
	assert_eq(art.current_state(), "crouch")
