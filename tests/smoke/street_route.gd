extends SceneTree
## Walks the Playtest 06 street route on the arrow keys: 150th Street and 12th
## Road, both ends of 12th Avenue, back through the residential streets, down
## 14th Avenue and out toward the service road, then all of it in reverse.
##
##   godot --headless --path . --fixed-fps 60 -s res://tests/smoke/street_route.gd -- <report.json> [straight|avoid|seek] [seed] [out|short]
##
## Reports who was out on each pass, anyone who appeared or vanished in view,
## and what the roaming prototype did (docs/DEV_TOOLS.md). A contact counts as a
## won fight without playing it: this measures the street, not combat.
## "out" stops at the far end. "short" is 12th Road and back, for filming:
## add --write-movie and a display.


func _initialize() -> void:
	# The driver names autoloads, which exist only once the tree is running.
	(func() -> void: root.add_child((load("res://tests/smoke/street_route_driver.gd") as GDScript).new() as Node)).call_deferred()
