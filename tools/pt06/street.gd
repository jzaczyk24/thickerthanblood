extends SceneTree
## Probe the actual west avenue tile collision with the player footprint.
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var level: Node = load("res://src/levels/whitestone/12th_ave_west.tscn").instantiate()
	root.add_child(level)
	await physics_frame
	await physics_frame
	var body: CharacterBody2D = level.get_node("World/Player")
	var routes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://docs/pt06/street.json")).driveway.routes
	var failed := 0
	for id: String in routes:
		var path: Array = routes[id]
		for i: int in range(1,path.size()):
			var a := Vector2(path[i-1][0],path[i-1][1])
			var b := Vector2(path[i][0],path[i][1])
			var hit := KinematicCollision2D.new()
			if body.test_move(Transform2D(0,a),b-a,hit,0.08,true):
				print(id," blocked ",a," to ",b," at ",hit.get_position()," by ",hit.get_collider())
				failed += 1
			else:
				print(id," cleared ",a," to ",b)
	level.queue_free()
	await process_frame
	quit(1 if failed else 0)
