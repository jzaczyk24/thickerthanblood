extends "res://tools/queens_shop_builder.gd"
## Atlas tile, rear collision edge and side display depth in game pixels.
const AREA := "jamaica"
const CUE := &"sutphin"


func _initialize() -> void:
	_shop("jamaica_sneakers", AREA, CUE, "rooms", 0, 218, 40)
	_shop("jamaica_records", AREA, CUE, "rooms", 1, 210, 32)
	_shop("indoor_mall", AREA, CUE, "rooms", 2, 196, 32)
	_shop("kingston_flame", AREA, CUE, "rooms", 3, 222, 34)
	_shop("jamaica_grocery", AREA, CUE, "corner", 3, 219, 28)
	quit(0 if _ok else 1)
