extends QueensFront
## Like the generated door triggers, facades are anchored at the threshold.
## Keys are scene IDs, independent of player-facing names and save keys.
const FRONTS := {
	"ClosedPalace": preload("res://assets/environment/flushing/keiths.png"),
	"Arcade": preload("res://assets/environment/flushing/arcade.png"),
	"Marlowes": preload("res://assets/environment/flushing/marlowes.png"),
	"Modells": preload("res://assets/environment/flushing/overtime.png"),
	"ShanghaiJohnnys": preload("res://assets/environment/flushing/johnnys.png"),
	"WushuTea": preload("res://assets/environment/flushing/wushu.png"),
	"FlushingClub": preload("res://assets/environment/flushing/club.png"),
	"KowloonBakery": preload("res://assets/environment/flushing/kowloon.png"),
	"MainStreetDeli": preload("res://assets/environment/flushing/deli.png"),
	"ArcadeMain": preload("res://assets/environment/flushing/main_door.png"),
	"GoldenDragonBbq": preload("res://assets/environment/flushing/bbq.png"),
	"ServiceDoor": preload("res://assets/environment/flushing/service.png"),
}


func _draw() -> void:
	var texture: Texture2D = FRONTS.get(String(name))
	if texture == null:
		super()
		return
	draw_texture(texture, Vector2(-texture.get_width() / 2.0, -texture.get_height()))
	draw_rect(Rect2(-texture.get_width() / 2.0, 0, texture.get_width(), 6), Color("24193244"))
	if name == &"ServiceDoor":
		draw_texture(preload("res://assets/environment/flushing/dumpster.png"), Vector2(-212, -64))
		draw_texture(preload("res://assets/environment/flushing/stock.png"), Vector2(78, -78))
