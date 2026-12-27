class_name PauseMenu
extends ListMenu
## Freezes the game: Resume, Return to title, Quit game. Opens with menu_open
## wherever nothing else claims that button (the 1990 prologue, combat, and
## over a 2002 conversation), and from the item menu's last row. It saves
## nothing (James: pause yes, save no), so leaving asks first.

enum Leaving { NONE, TITLE, QUIT }

const ROWS: Array[String] = ["Resume", "Return to title", "Quit game"]
const UNSAVED: String = "Anything not saved will be lost."

## Asked before menu_open pauses; unset means always.
var allowed: Callable

var _leaving: Leaving = Leaving.NONE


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


func _exit_tree() -> void:
	if is_open():
		get_tree().paused = false


func _physics_process(delta: float) -> void:
	if not is_open():
		if _guard.take(&"menu_open") and (not allowed.is_valid() or allowed.call()):
			open()
		return
	# Back first: Esc is both cancel and menu_open.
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
	show_list("Paused", PackedStringArray(ROWS))
	_select(0)


func _on_pick(index: int) -> void:
	if not is_confirming():
		match index:
			0:
				close()
			1:
				_confirm(Leaving.TITLE)
			2:
				_confirm(Leaving.QUIT)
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
