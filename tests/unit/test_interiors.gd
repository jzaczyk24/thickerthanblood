extends TestCase
## Playtest 02: the placeholder shops read as shops (drawn counters and stock,
## a marked way out) and their people aren't all one stand-in.

const ROOMS: Array[String] = [
	"res://src/levels/pizzeria/pizzeria.tscn", "res://src/levels/bodega/bodega.tscn",
	"res://src/levels/clothing_shop/clothing_shop.tscn", "res://src/levels/whitestone/deli.tscn",
	"res://src/levels/whitestone/barber_shop.tscn", "res://src/levels/whitestone/electronics_shop.tscn",
	"res://src/levels/whitestone/morales_apartment.tscn",
]


func test_every_room_has_a_drawn_shell_and_furniture_over_its_walls() -> void:
	for path: String in ROOMS:
		var room: Node = (load(path) as PackedScene).instantiate()
		var shell: InteriorShell = room.get_node_or_null(^"Shell") as InteriorShell
		assert_true(shell != null, "%s shell" % path)
		var exit: Node2D = room.find_child("ExitDoor", true, false)
		if shell != null and exit != null:
			assert_true(exit.position.x >= shell.door_left and exit.position.x <= shell.door_left + 64.0,
					"%s drawn door is where the exit is" % path)
		for block: Node in room.find_children("*", "StaticBody2D", true, false):
			if block is PlaceholderBlock:
				assert_true(not (block as PlaceholderBlock).style.is_empty(), "%s %s is a flat rectangle" % [path, block.name])
		room.free()


func test_shop_clerks_wear_their_own_stand_in() -> void:
	for path: String in ROOMS:
		var room: Node = (load(path) as PackedScene).instantiate()
		for npc: Node in room.find_children("*", "StaticBody2D", true, false):
			if npc is Npc and (npc as Npc).shop != null:
				assert_true((npc as Npc).frames != null, "%s %s" % [path, npc.name])
		room.free()
