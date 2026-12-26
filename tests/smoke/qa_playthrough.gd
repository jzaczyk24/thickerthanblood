extends SceneTree
## Full-input QA playthrough (polish pass, 2026-12-20): New Game through the
## whole prologue with every approach walked on foot (no placing), then on
## 150th Street 2002 to Freddy's, the counter, a slice, back out, and the
## first street fight, played through the combat menus, then the playtest 02
## route (tests/support/route_walkthrough.gd): Mrs. Russo, the 14th Avenue
## shops, Pinche Gato to the end, home, save and Continue. Saves a screenshot
## at each beat plus report.txt (transcript, walk misses, timings) and audio.csv
## (every cue asked for and heard, and left and right levels; audio_log.gd).
## Needs a display for screenshots (xvfb-run); runs headless without them.
##
##   xvfb-run godot --path . -s res://tests/smoke/qa_playthrough.gd -- <output dir> [wait|slice]
##
## "wait" plays the other prologue branch; "slice" skips the prologue and
## plays only Freddy's and the first fight.


func _initialize() -> void:
	_start.call_deferred()


func _start() -> void:
	var driver: Node = (load("res://tests/smoke/qa_playthrough_driver.gd") as GDScript).new() as Node
	root.add_child(driver)
