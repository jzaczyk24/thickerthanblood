class_name HudSafeArea
extends RefCounted
## Where the persistent field HUD may sit (Playtest 07).
##
## Rooms and streets put their signs along the top of the screen, so the
## top band belongs to the art. The corner tag (street name, map and menu
## buttons) goes in the bottom-left corner. Dialogue, which uses the bottom
## band, hides the tag while it's up.

## Gap kept from the screen's edges.
const MARGIN: float = 8.0


## The position that puts [param panel] in the bottom-left corner.
static func bottom_left(panel: Control) -> Vector2:
	var screen: Vector2 = panel.get_viewport_rect().size
	return Vector2(MARGIN, screen.y - panel.get_combined_minimum_size().y - MARGIN).floor()
