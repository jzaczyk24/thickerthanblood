class_name PauseMenu
extends ListMenu
## Freezes the game: Resume, Return to title, Quit game. Opens with menu_open
## wherever nothing else claims that button (the 1990 prologue, combat, and
## over a 2002 conversation), and from the item menu's last row. It saves
## nothing (James: pause yes, save no), so leaving asks first.

enum Leaving { NONE, TITLE, QUIT }

const ROWS: Array[String] = ["Resume", "Return to title", "Quit game", "Controls"]
## Shown in a development slice only; its page is loaded by path.
const DEV_ROW: String = "Development"
const DEV_PAGE: String = "res://src/dev/dev_pause.gd"
const UNSAVED: String = "Anything not saved will be lost."

## Asked before menu_open pauses; unset means always.
var allowed: Callable

var _leaving: Leaving = Leaving.NONE
## The Controls page (running: hold or toggle, and its button).
var _controls: bool = false
## The development page while it is showing, else null.
var _dev: RefCounted
## Waiting for the button or key to run with.
var _listening: bool = false


func _init() -> void:
	super()
	name = "PauseMenu"
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS


func open() -> void:
	get_tree().paused = true
	_show_main()


func is_confirming() -> bool:
	return _leaving != Leaving.NONE


func close() -> void:
	if not is_open():
		return
	super.close()
	# Unpause a tick later, so the closing press reaches nothing underneath.
	await get_tree().physics_frame
	if not is_open():
		get_tree().paused = false


func is_on_controls() -> bool:
	return _controls


func is_listening() -> bool:
	return _listening


func _input(event: InputEvent) -> void:
	if not _listening or not is_open() or not event.is_pressed() or event.is_echo() \
			or not (event is InputEventKey or event is InputEventJoypadButton):
		return
	get_viewport().set_input_as_handled()
	_listening = false
	var bound: bool = not event.is_action(&"cancel") and RunSettings.rebind(event)
	_show_controls(1)
	if not bound and not event.is_action(&"cancel"):
		set_message("That one is already in use.")
	_guard.arm(&"interact")
	_guard.arm(&"cancel")
	_guard.arm(&"menu_open")


func _exit_tree() -> void:
	if is_open():
		get_tree().paused = false


func _physics_process(delta: float) -> void:
	if not is_open():
		if _guard.take(&"menu_open") and (not allowed.is_valid() or allowed.call()):
			open()
		return
	if _listening:
		return
	# Back first: Esc is both cancel and menu_open.
	if _controls and _guard.take(&"cancel"):
		_guard.take(&"menu_open")
		_show_main()
		_select(ROWS.find("Controls"))
		return
	if _dev != null and _guard.take(&"cancel"):
		_guard.take(&"menu_open")
		_show_main()
		return
	if is_confirming() and _guard.take(&"cancel"):
		_guard.take(&"menu_open")
		_show_main()
		return
	if _guard.take(&"menu_open"):
		close()
		return
	super(delta)


func _show_main() -> void:
	_leaving = Leaving.NONE
	_controls = false
	_listening = false
	_dev = null
	show_list("Paused", PackedStringArray(rows()))
	_select(0)


## The first page's rows.
func rows() -> Array[String]:
	var out: Array[String] = ROWS.duplicate()
	if DevBuild.enabled() and DevBuild.in_session():
		out.append(DEV_ROW)
	return out


func _show_dev(row: int) -> void:
	show_list("Development", _dev.call(&"rows", get_tree()) as PackedStringArray)
	_select(row)


func _show_controls(row: int) -> void:
	_controls = true
	show_list("Controls", PackedStringArray([
			"Run: %s" % ("Toggle" if RunSettings.toggle else "Hold"),
			"Run button: %s / %s" % [RunSettings.button_name(), RunSettings.key_name()],
			"Back",
	]))
	set_message("")
	_select(row)


func _on_pick(index: int) -> void:
	if _dev != null:
		var after: String = _dev.call(&"pick", index, get_tree())
		if after == "close":
			close()
		elif after == "back":
			_show_main()
			_select(ROWS.size())
		else:
			_show_dev(index)
		return
	if _controls:
		match index:
			0:
				RunSettings.set_toggle(not RunSettings.toggle)
				_show_controls(0)
			1:
				_listening = true
				set_message("Press a button or key to run with. Cancel to keep it.")
			2:
				_show_main()
				_select(ROWS.find("Controls"))
		return
	if not is_confirming():
		match index:
			0:
				close()
			1:
				_confirm(Leaving.TITLE)
			2:
				_confirm(Leaving.QUIT)
			3:
				_show_controls(0)
			4:
				_dev = (load(DEV_PAGE) as GDScript).new() as RefCounted
				_show_dev(0)
		return
	if index == 0:
		_show_main()
	elif _leaving == Leaving.TITLE:
		to_title()
	else:
		MusicManager.quit_game()


func _confirm(leaving: Leaving) -> void:
	_leaving = leaving
	var what: String = ROWS[1] if leaving == Leaving.TITLE else ROWS[2]
	show_list(what + "?", PackedStringArray(["Cancel", what]), UNSAVED)
	_select(0)


func to_title() -> void:
	get_tree().paused = false
	MusicManager.play_confirmation(MusicManager.config.return_to_title_cue)
	get_tree().change_scene_to_file.call_deferred(GameState.TITLE_SCENE)
