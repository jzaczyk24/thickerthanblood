class_name SubwayStair
extends Node2D
## An entrance to the underground 7 at Main Street: a stairwell with its
## railing and green globe. A reserved travel node: the train isn't open yet.
## No elevated structure belongs here (docs/levels/QUEENS_PLACEMENT.md).

const STAIR := preload("res://assets/environment/flushing/subway.png")


## Another line's own painted entrance, same size and origin. Empty uses the
## underground 7's.
@export var art: Texture2D


func _draw() -> void:
	draw_texture(art if art != null else STAIR, Vector2(-48, -80))
