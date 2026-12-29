class_name FieldLooks
extends RefCounted
## Each traveler's walking sprites.
##
## Sergio and Alex have James's eight-direction sheets. Tina and Darius have no
## walking art yet, so development uses a stand-in cut from their own combat
## idle frame: one view, mirrored for the other side, with a one-pixel bob for
## a step. Exact art request: docs/party/PARTY01_ASSETS.md.

const SHEETS: Dictionary[StringName, String] = {
	&"player": "res://assets/characters/sergio/sergio_frames.tres",
	&"alex": "res://assets/characters/alex/alex_frames.tres",
}
const STAND_INS: Dictionary[StringName, String] = {
	&"tina": "res://assets/combat/party/tina_battle.tres",
	&"darius": "res://assets/combat/party/darius_battle.tres",
}

static var _cache: Dictionary[StringName, SpriteFrames] = {}


static func is_stand_in(id: StringName) -> bool:
	return STAND_INS.has(id)


static func frames(id: StringName) -> SpriteFrames:
	if not _cache.has(id):
		_cache[id] = _stand_in(id) if STAND_INS.has(id) else load(SHEETS.get(id, SHEETS[&"player"])) as SpriteFrames
	return _cache[id]


static func _stand_in(id: StringName) -> SpriteFrames:
	var battle: SpriteFrames = load(STAND_INS[id]) as SpriteFrames
	var art: Image = battle.get_frame_texture(&"idle_w", 0).get_image()
	art.convert(Image.FORMAT_RGBA8)
	var mirrored: Image = art.duplicate() as Image
	mirrored.flip_x()
	var out := SpriteFrames.new()
	out.remove_animation(&"default")
	# The art faces west, so east-side headings mirror it.
	for direction: int in 8:
		var heading: String = Direction8.name_of(direction).to_lower()
		var image: Image = mirrored if heading in ["e", "ne", "se"] else art
		var still: ImageTexture = ImageTexture.create_from_image(image)
		var up := Image.create_empty(image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8)
		up.blit_rect(image, Rect2i(0, 1, image.get_width(), image.get_height() - 1), Vector2i.ZERO)
		var step: ImageTexture = ImageTexture.create_from_image(up)
		out.add_animation("idle_" + heading)
		out.add_frame("idle_" + heading, still)
		out.add_animation("walk_" + heading)
		out.set_animation_speed("walk_" + heading, 7.0)
		out.add_frame("walk_" + heading, step)
		out.add_frame("walk_" + heading, still)
	return out
