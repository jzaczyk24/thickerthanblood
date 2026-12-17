extends SceneTree
## Plays through the vertical slice with audio on and records what the Master
## bus actually outputs, to check the music in real gameplay rather than in
## isolation. Not part of the unit suite (it takes about two minutes).
##
##   godot --path . -s res://tests/smoke/music_smoke.gd -- <output dir>
##
## Writes music_smoke.wav (the mixed output), timeline.txt and screenshots to
## the output dir (default user://music_smoke). Uses the real scenes, doors,
## encounter trigger and combat; only walking is shortened by placing the
## player on each door.



func _initialize() -> void:
	# Loaded at run time: -s scripts compile before autoloads exist, and the
	# driver uses classes that refer to GameState and MusicManager.
	_start.call_deferred()


func _start() -> void:
	var driver: Node = (load("res://tests/smoke/music_smoke_driver.gd") as GDScript).new() as Node
	root.add_child(driver)
