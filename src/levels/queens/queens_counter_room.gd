extends NeighborhoodLevel
## A Queens room whose counter sells: the painted counter gets a clerk behind
## it and the normal shop menu in front. Only the leader can reach it. Stock is
## existing items at existing prices (tools/data/queens_shops.json).

## How much of the clerk's frame shows above the counter.
const BEHIND: int = 42

@export var shop: ShopData
@export var staff_frames: SpriteFrames
## The clerk's middle and the painted counter's top edge.
@export var staff_at: Vector2
## The front of the counter's collision.
@export var counter_y: float = 0.0


func _ready() -> void:
	super()
	var frame: Texture2D = staff_frames.get_frame_texture(&"idle_s", 0)
	var upper := AtlasTexture.new()
	upper.atlas = frame
	upper.region = Rect2(0, 0, frame.get_width(), BEHIND)
	var clerk := Sprite2D.new()
	clerk.name = "Clerk"
	clerk.texture = upper
	clerk.position = staff_at
	clerk.offset.y = -BEHIND / 2.0
	$World.add_child(clerk)
	var register := Interactable.new()
	register.name = "Counter"
	register.prompt_verb = "Shop"
	register.position = Vector2(staff_at.x, counter_y)
	var reach := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(96, 16)
	reach.shape = shape
	register.add_child(reach)
	register.interacted.connect(func(_by: Node2D) -> void: shop_menu.open(shop))
	$World.add_child(register)
