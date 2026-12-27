extends SceneTree
## Films one part of the game at normal speed with its sound, for a writing or
## art review (Playtest 06). Played with real input, reading each line at an
## easy pace. Record it with Godot's own movie writer:
##
##   xvfb-run -a godot --path . --rendering-driver opengl3 --fixed-fps 30 \
##       --write-movie <out.avi> -s res://tests/smoke/review_film.gd -- <film>
##
## Films: news (Alex's room to the end of the evening), sink_stay, sink_follow
## (Good Plates and the chapter card), pinche_gato (the whole story, cutting
## between its places), rooms <id ...> (walk in, use, leave, for each room in
## tools/data/scale/landmarks.json).


func _initialize() -> void:
	# The driver names autoloads, which exist only once the tree is running.
	(func() -> void: root.add_child((load("res://tests/smoke/review_film_driver.gd") as GDScript).new() as Node)).call_deferred()
