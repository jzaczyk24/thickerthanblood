class_name CarMenu
extends ListMenu
## Where to drive (Whitestone 09): every Whitestone block, the car's own marked,
## and the rest of Queens behind one row. Cancel closes it (or steps back from
## the Queens list) and nothing changes.

const HERE: String = "  (parked here)"
const QUEENS_ROW: String = "Somewhere else in Queens"
const STAY_ROW: String = "Not yet"
const BACK_ROW: String = "Back to Whitestone"

var stops: CarStops
var _in_queens: bool = false
var _destinations: Array[TravelDestination] = []


func open() -> void:
	_show_blocks()
	_select(_index_of_here())


func is_listing_queens() -> bool:
	return _in_queens


func _physics_process(delta: float) -> void:
	if not is_open():
		return
	if _in_queens and _guard.take(&"cancel"):
		_show_blocks()
		return
	super(delta)


func _on_pick(index: int) -> void:
	if _in_queens:
		if index >= _destinations.size():
			_show_blocks()
			return
		var destination: StringName = _destinations[index].id
		close()
		stops.drive_to_queens(destination)
		return
	if index < CarStops.STOPS.size():
		var id: StringName = CarStops.STOPS[index]["id"]
		if id == CarStops.current():
			set_message("The car is already here.")
			return
		close()
		stops.drive_to_stop(id)
	elif _options[index] == QUEENS_ROW:
		_show_queens()
	else:
		close()


func _show_blocks() -> void:
	_in_queens = false
	var rows := PackedStringArray()
	var here: StringName = CarStops.current()
	for stop: Dictionary in CarStops.STOPS:
		rows.append(String(stop["label"]) + (HERE if stop["id"] == here else ""))
	if not queens_destinations().is_empty():
		rows.append(QUEENS_ROW)
	rows.append(STAY_ROW)
	var was_open: bool = is_open()
	show_list("Where to?  Parked: %s" % CarStops.find(here)["label"], rows)
	if was_open:
		set_message("")
		_select(rows.find(QUEENS_ROW))


func _show_queens() -> void:
	_in_queens = true
	_destinations = queens_destinations()
	var rows := PackedStringArray()
	for entry: TravelDestination in _destinations:
		rows.append(entry.prompt.trim_suffix("."))
	rows.append(BACK_ROW)
	show_list("Where in Queens?", rows)
	set_message("")
	_select(0)


## The places outside Whitestone on offer now.
static func queens_destinations() -> Array[TravelDestination]:
	var out: Array[TravelDestination] = []
	if WhitestoneStreet.queens_open:
		out = WorldTravel.open_destinations()
	return out


func _index_of_here() -> int:
	var here: StringName = CarStops.current()
	for i: int in CarStops.STOPS.size():
		if CarStops.STOPS[i]["id"] == here:
			return i
	return 0
