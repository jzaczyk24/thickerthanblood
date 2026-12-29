class_name DevBuild
extends RefCounted
## The development build switch and the few things normal code needs to know
## about a development session (docs/adr/0047). Everything else development
## only lives in src/dev/ and data/dev/, is loaded by path, and is left out
## of production exports (tools/macos/export_presets.macos.cfg).

## The custom export feature of the development preset.
const FEATURE: StringName = &"ttb_dev"

## Overridable so tests can check a production build gets nothing.
static var available: Callable = func() -> bool:
	return OS.has_feature(FEATURE) or OS.has_feature(&"editor")

## The slice being played, &"" outside a development session.
static var slice: StringName = &""
## The player's own save slot, kept while a slice uses its own.
static var production_save_path: String = ""
## Walked-into enemies ignore the player while true.
static var encounters_off: bool = false
## Who fights beside Sergio, replacing an encounter's own list when set.
static var party_override: Array[StringName] = []


static func enabled() -> bool:
	return available.call()


static func in_session() -> bool:
	return slice != &""


## Ends a development session: the production save slot comes back and every
## development switch is off. Harmless outside one.
static func leave() -> void:
	if production_save_path != "":
		SaveGame.path = production_save_path
	production_save_path = ""
	slice = &""
	encounters_off = false
	party_override = []
	TrafficDirector.qa_seed = 0
