class_name CombatSettings
extends RefCounted
## The player's ATB combat options (ADR 0025): Wait or Active mode and how
## fast the battle clock runs. Pacing only: neither changes a rule, a
## reward or an encounter. Stored in the "combat" section of
## user://settings.cfg beside the other settings.

## Wait: the clock stops while a command menu is open. Active: it doesn't.
enum Mode { WAIT, ACTIVE }

const SETTINGS_PATH: String = "user://settings.cfg"
const SECTION: String = "combat"
const MIN_SPEED: int = 1
const MAX_SPEED: int = 5
const DEFAULT_SPEED: int = 3
## Real seconds per simulation step. The scene only ever advances the clock
## in whole steps, so frame rate never changes what the battle sees.
const FIXED_STEP: float = 1.0 / 60.0
## Clock units per real second at each battle speed (index 0 is speed 1).
## Speed 3 fills a SPD 10 standard turn (10 units) in about 3.5 s; speed 5
## is about 2.5 times that.
const RATES: Array[float] = [1.2, 1.9, 2.9, 4.4, 7.25]

var mode: Mode = Mode.WAIT
var battle_speed: int = DEFAULT_SPEED
## Where the settings live; empty never touches disk (tests).
var path: String = SETTINGS_PATH


## Clock units the battle advances per fixed step at the current speed.
func units_per_step() -> float:
	return RATES[clampi(battle_speed, MIN_SPEED, MAX_SPEED) - 1] * FIXED_STEP


func load_settings() -> void:
	var file := ConfigFile.new()
	if path.is_empty() or file.load(path) != OK:
		return
	var stored: int = int(file.get_value(SECTION, "mode", Mode.WAIT))
	mode = stored as Mode if stored in [Mode.WAIT, Mode.ACTIVE] else Mode.WAIT
	battle_speed = clampi(int(file.get_value(SECTION, "battle_speed", DEFAULT_SPEED)), MIN_SPEED, MAX_SPEED)


func save_settings() -> void:
	if path.is_empty():
		return
	var file := ConfigFile.new()
	file.load(path)  # Keep other sections; missing is fine.
	file.set_value(SECTION, "mode", mode)
	file.set_value(SECTION, "battle_speed", battle_speed)
	var err: Error = file.save(path)
	if err != OK:
		push_warning("CombatSettings: couldn't save to %s: %s" % [path, error_string(err)])
