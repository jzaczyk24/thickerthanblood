class_name GantryPreset
extends Resource
## A reproducible Gantry Plaza fight for development and tests (the Gantry
## lab's presets, ADR 0021): who is in the party and what they wear, which
## movement it starts in, the bag, the relationships and the seed. Written by
## tools/build_gantry_data.gd; never used by the story.

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
## Party character ids in slot order (player first when present).
@export var members: Array[StringName] = [&"player", &"alex", &"darius", &"tina"]
## A loadout per character id (none: nothing worn).
@export var loadouts: Dictionary[StringName, LoadoutData] = {}
## Extra pieces per character id, put on after the loadout (a melee weapon,
## Golden Gloves, a holstered handgun...).
@export var extras: Dictionary[StringName, Array] = {}
## Who wears Ettore's Watch (character id, empty: nobody).
@export var watch_wearer: StringName = &""
## Base stats in percent (an underleveled party: less than 100).
@export_range(10, 200) var stat_percent: int = 100
## Every bond at its top rank (and the contacts that come with them).
@export var all_bonds: bool = false
## Sergio's style ranks (1-3) and neighborhoods completed; Sergio's His
## Father's Hands unlocked.
@export_range(1, 3) var sergio_rank: int = 1
@export var neighborhoods: int = 0
@export var fathers_hands: bool = false
## Item path -> count.
@export var bag: Dictionary[String, int] = {}
## Which movement the fight starts in (0-2) and the bar's HP percent.
@export_range(0, 2) var start_phase: int = 0
@export_range(1, 100) var start_health_percent: int = 100
@export var seed: int = 2002
