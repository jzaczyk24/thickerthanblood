class_name MapAreas
extends RefCounted
## Explorable places that no [Neighborhood] street table covers: the map
## button shows an [AreaMap] page naming them, with no streets drawn.
##
## To give a future place a page, add one line to [constant AREAS]. A place
## that becomes part of a neighborhood (its own .tres in data/neighborhoods/,
## found automatically) gets the full map instead and can be removed here.
## Names only: nothing here invents streets or floor plans.

const PROLOGUE: String = "res://src/levels/prologue/"
const VENUES: String = "res://src/levels/queens/"

## scene path -> [area, place, interior]. An area of "" means the year of
## the prologue's current stage (1990 or 2002).
const AREAS: Dictionary[String, Array] = {
	VENUES + "astoria_gym.tscn": ["Astoria", "Boxing gym", true],
	VENUES + "flushing_club.tscn": ["Flushing", "Club", true],
	VENUES + "jackson_heights_restaurant.tscn": ["Jackson Heights", "La Esquina Colombiana", true],
	VENUES + "jamaica_storefront.tscn": ["Jamaica", "Darius's storefront", true],
	VENUES + "lic_warehouse.tscn": ["Long Island City", "Warehouse", true],
	VENUES + "ems_station.tscn": ["Queens", "EMS station", true],
	VENUES + "underground_venue.tscn": ["Queens", "Underground wrestling card", true],
	VENUES + "gantry/entrance.tscn": ["Long Island City", "Gantry Plaza · Park entrance", false],
	VENUES + "gantry/promenade.tscn": ["Long Island City", "Gantry Plaza · Promenade", false],
	VENUES + "gantry/pier.tscn": ["Long Island City", "Gantry Plaza · Fishing pier", false],
	VENUES + "gantry/overlook.tscn": ["Long Island City", "Gantry Plaza · Overlook", false],
	VENUES + "gantry/tracks.tscn": ["Long Island City", "Gantry Plaza · Freight tracks", false],
	VENUES + "gantry/plaza.tscn": ["Long Island City", "Gantry Plaza · Twin gantries", false],
	VENUES + "gantry/arena.tscn": ["Long Island City", "Gantry Plaza · Transfer bridge", false],
	PROLOGUE + "morales_house.tscn": ["1990", "Morales house", true],
	PROLOGUE + "street_1990.tscn": ["1990", "Outside the Morales house", false],
	PROLOGUE + "lou_landing.tscn": ["1990", "Lou's landing", true],
	PROLOGUE + "bakery.tscn": ["1990", "Bakery", true],
	PROLOGUE + "sergio_room.tscn": ["1990", "Sergio's room", true],
	PROLOGUE + "alex_room.tscn": ["Malba, 1990", "Alex's room", true],
	PROLOGUE + "malba_house.tscn": ["", "DiStefano kitchen, Malba", true],
	PROLOGUE + "fathers_hands_memory.tscn": ["A memory", "Morales kitchen", true],
}


static func has(scene_path: String) -> bool:
	return AREAS.has(scene_path)


static func area_of(scene_path: String) -> String:
	var area: String = AREAS[scene_path][0]
	if not area.is_empty():
		return area
	return "Malba, 2002" if str(GameState.get_flag(PrologueScene.STAGE_FLAG, "")) == "2002" else "Malba, 1990"


static func place_of(scene_path: String) -> String:
	return AREAS[scene_path][1]


static func is_interior(scene_path: String) -> bool:
	return AREAS[scene_path][2]
