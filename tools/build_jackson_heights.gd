extends "res://tools/queens_shop_builder.gd"
## Atlas tile, back counter edge and side furniture width in game pixels.
const AREA := "jackson_heights"
const CUE := &"roosevelt_after_five"


func _initialize() -> void:
	_shop("jackson_saris", AREA, CUE, "rooms", 0, 230, 40)
	_shop("jackson_bakery", AREA, CUE, "rooms", 1, 237, 32)
	_shop("spice_lotus", AREA, CUE, "rooms", 2, 212, 44)
	_shop("abuelas", AREA, CUE, "rooms", 3, 220, 35)
	_shop("roosevelt_grocery", AREA, CUE, "corner", 3, 210, 32)
	quit(0 if _ok else 1)
