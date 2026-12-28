extends SceneTree
## Walks and runs the FL01 routes through the real Flushing scene with the
## player's own input, and prints the game time each takes.
##
##   godot --headless --path . --fixed-fps 60 -s res://tools/measure_flushing.gd

const STREET: String = "res://src/levels/queens/streets/flushing.tscn"
const TILE: float = 32.0
## Waypoints in tiles.
const ROUTES: Dictionary = {
	"Northern Blvd to the Kissena junction": [[365, 22], [365, 718]],
	"Main & Roosevelt to Prince St": [[365, 555], [153, 555]],
	"Main & Roosevelt to the loading court": [[365, 555], [365, 451], [250.5, 451], [250.5, 493]],
	"Primary exploration loop": [[365, 555], [365, 22], [153, 22], [153, 647], [365, 647], [365, 555], [615, 555], [615, 451], [365, 451], [365, 555]],
}


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var run_settings: GDScript = load("res://src/actors/player/run_settings.gd")
	change_scene_to_file(STREET)
	for i: int in 30:
		await physics_frame
	var player: CharacterBody2D = current_scene.get_node(^"World/Player")
	var failed: bool = false
	for route: String in ROUTES:
		var line: String = route + ":"
		for running: bool in [false, true]:
			run_settings.set(&"path", "")
			run_settings.call(&"reset")
			if running:
				Input.action_press(&"run")
			var points: Array = ROUTES[route]
			player.global_position = Vector2(points[0][0], points[0][1]) * TILE
			await physics_frame
			var ticks: int = 0
			var tiles: float = 0.0
			for n: int in range(1, points.size()):
				var goal := Vector2(points[n][0], points[n][1]) * TILE
				tiles += goal.distance_to(Vector2(points[n - 1][0], points[n - 1][1]) * TILE) / TILE
				var stuck: int = 0
				while player.global_position.distance_to(goal) > 8.0 and stuck < 120:
					var before: Vector2 = player.global_position
					var gap: Vector2 = goal - before
					for pair: Array in [[&"move_left", -gap.x], [&"move_right", gap.x], [&"move_up", -gap.y], [&"move_down", gap.y]]:
						if pair[1] > 4.0:
							Input.action_press(pair[0])
						else:
							Input.action_release(pair[0])
					await physics_frame
					ticks += 1
					stuck = stuck + 1 if player.global_position.distance_to(before) < 0.5 else 0
				if stuck >= 120:
					line += " SNAGGED at %s" % str(player.global_position / TILE)
					failed = true
					break
			for action: StringName in [&"move_left", &"move_right", &"move_up", &"move_down", &"run"]:
				Input.action_release(action)
			line += " %s %.0f s (%.0f tiles)" % ["run" if running else "walk", ticks / float(Engine.physics_ticks_per_second), tiles]
		print(line)
	quit(1 if failed else 0)
