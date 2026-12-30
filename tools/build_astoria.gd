extends "res://tools/queens_shop_builder.gd"
## Build Astoria interiors before running build_queens_streets.gd.
const SHOPS := ["jupiter_diner", "taverna_athena", "prague_hall", "astoria_cafe"]


func _initialize() -> void:
	for i: int in SHOPS.size():
		_shop(SHOPS[i], "astoria", &"last_stop_on_the_n", "rooms", i,
				[178.0, 180.0, 190.0, 188.0][i], [44.0, 42.0, 56.0, 42.0][i])
	quit(0 if _ok else 1)
