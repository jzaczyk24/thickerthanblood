extends SceneTree
## Headless texture-layer proofs only. See README.md.
func _initialize() -> void:
	# Loaded at run time: -s scripts compile before autoloads exist.
	_start.call_deferred()


func _start() -> void:
	root.add_child((load("res://docs/pt08/art/proof.gd") as GDScript).new() as Node)
