extends SceneTree
## Combat evaluation numbers (polish pass, 2026-12-20): seeded simulations of
## the first street fight and the Gantry finale, through the real Battle
## rules and AI, plus an input-map audit for controller play. Writes
## <out>/combat_eval.txt. Report-only: it changes nothing.
##
##   godot --headless --path . -s res://tests/smoke/combat_eval.gd -- <output dir> [gantry seeds]


func _initialize() -> void:
	_start.call_deferred()


func _start() -> void:
	var driver: Node = (load("res://tests/smoke/combat_eval_driver.gd") as GDScript).new() as Node
	root.add_child(driver)
