extends Node
## Driver for tests/smoke/interiors_gallery.gd; see there.

const PROLOGUE: String = "res://src/levels/prologue/"
const WHITESTONE: String = "res://src/levels/whitestone/"
## [shot name, scene, spawn, prologue stage, [[feet position, facing], ...]]
const ROOMS: Array = [
	["morales_kitchen_1990", PROLOGUE + "morales_house.tscn", &"kitchen", &"garage", [[Vector2(310, 312), Vector2.LEFT], [Vector2(450, 340), Vector2.RIGHT]]],
	["lou_landing", PROLOGUE + "lou_landing.tscn", &"stairs", &"carry", [[Vector2(150, 300), Vector2.UP]]],
	["bakery", PROLOGUE + "bakery.tscn", &"entry", &"street", [[Vector2(330, 285), Vector2.UP]]],
	["malba_kitchen", PROLOGUE + "malba_house.tscn", &"kitchen", &"evening", [[Vector2(140, 320), Vector2.LEFT]]],
	["alex_room", PROLOGUE + "alex_room.tscn", &"door", &"left_channel", [[Vector2(490, 300), Vector2.RIGHT]]],
	["sergio_room", PROLOGUE + "sergio_room.tscn", &"door", &"packing", [[Vector2(300, 320), Vector2.UP]]],
	["jimmys_pizza", "res://src/levels/pizzeria/pizzeria.tscn", &"entrance", &"", [[Vector2(170, 270), Vector2.LEFT], [Vector2(330, 232), Vector2.UP]]],
	["bodega", "res://src/levels/bodega/bodega.tscn", &"entrance", &"", [[Vector2(336, 240), Vector2.LEFT]]],
	["clothing_shop", "res://src/levels/clothing_shop/clothing_shop.tscn", &"entrance", &"", [[Vector2(316, 192), Vector2.RIGHT]]],
	["deli", WHITESTONE + "deli.tscn", &"entrance", &"", []],
	["barber_shop", WHITESTONE + "barber_shop.tscn", &"entrance", &"", []],
	["electronics_shop", WHITESTONE + "electronics_shop.tscn", &"entrance", &"", []],
	["morales_apartment_2002", WHITESTONE + "morales_apartment.tscn", &"entrance", &"", []],
]

var _out: String = "user://interiors"


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if not args.is_empty():
		_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	_run.call_deferred()


func _run() -> void:
	var only: String = OS.get_cmdline_user_args()[1] if OS.get_cmdline_user_args().size() > 1 else ""
	var gs: Node = get_tree().root.get_node(^"GameState")
	for room: Array in ROOMS:
		if not only.is_empty() and not only in String(room[0]):
			continue
		gs.call(&"reset")
		gs.call(&"set_flag", &"pro_dad_asked")
		if room[3] != &"":
			gs.call(&"set_flag", &"pro_stage", room[3])
		gs.call(&"set_location", room[1], room[2])
		get_tree().change_scene_to_file(room[1])
		var level: Node = null
		for i: int in 150:
			await get_tree().physics_frame
			level = get_tree().current_scene
		for i: int in 40:
			var box: Node = level.get(&"dialogue_box")
			if box == null or not box.call(&"is_open"):
				break
			Input.action_press(&"interact")
			await get_tree().physics_frame
			Input.action_release(&"interact")
			for f: int in 20:
				await get_tree().physics_frame
		await _shot("%s_0_arrival" % room[0])
		var player: Node2D = level.get(&"player")
		var spots: Array = room[4]
		for n: int in spots.size():
			player.global_position = spots[n][0]
			player.set(&"facing", spots[n][1])
			player.reset_physics_interpolation()
			for i: int in 20:
				await get_tree().physics_frame
			await _shot("%s_%d" % [room[0], n + 1])
	get_tree().quit(0)


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join(name + ".png"))
