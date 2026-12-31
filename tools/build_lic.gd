extends "res://tools/queens_shop_builder.gd"
## Long Island City field locations. Gantry Plaza is build_gantry_park.gd's.
const AREA := "long_island_city"
const CUE := &"eminent_domain"


func _initialize() -> void:
	_shop("vernon_jackson_diner", AREA, CUE, "rooms", 0, 222, 50)
	_shop("tio_pepes", AREA, CUE, "truck", 1, 206, 43)
	_shop("distefano_office", AREA, &"imported_goods", "rooms", 2, 236, 56)
	_shop("lic_works", AREA, CUE, "rooms", 3, 233, 42)
	quit(0 if _ok else 1)
