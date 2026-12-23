extends SceneTree
## How much a second brother changes the two shared early fights (playtest 03):
## the same seeded fights with Sergio alone and with Alex, numbers only.
## Attack: basic attacks on the first enemy standing. Skills: the strongest
## damaging skill they can afford, else attack. No items, Guard or calls.
##
##   godot --headless --path . -s res://tests/sim/brothers_sim.gd


func _initialize() -> void:
	_start.call_deferred()


func _start() -> void:
	var driver: RefCounted = (load("res://tests/sim/brothers_sim_driver.gd") as GDScript).new() as RefCounted
	driver.call(&"run")
	quit()
