class_name FirearmRules
extends Resource
## The one set of handgun and Taser numbers (docs/COMBAT_DESIGN.md,
## "Firearms and escalation", "Handgun collection", "Tina's Taser"; ADR
## 0015). Every handgun model reads these: same damage, accuracy, action
## costs, capacity and reload. Only names, descriptions and looks differ.
## Authored by tools/build_firearms_data.gd in data/weapons/firearm_rules.tres.
## First-pass PLACEHOLDER numbers.

## Accuracy points added to a shot's hit chance.
@export var accuracy_points: int = 15
## Rounds a handgun holds (a shared abstract capacity).
@export var capacity: int = 6
## Work each firearm action costs: drawing, firing, reloading, holstering
## are full turns.
@export var draw_recovery: float = 100.0
@export var fire_recovery: float = 100.0
@export var reload_recovery: float = 100.0
@export var holster_recovery: float = 100.0
## A clean hit: an ordinary opponent is taken out of the fight (damage =
## their HP, fatal protection still applies); an elite loses this percent of
## max HP; a boss this percent, within the current bar; a party member this.
@export var elite_percent: int = 60
@export var boss_percent: int = 35
@export var party_percent: int = 60

@export_group("Taser")
## Cartridges the Taser holds.
@export var taser_capacity: int = 2
## Minimal damage, percent of STR.
@export var taser_power: int = 10
## Ride the Lightning's incapacitation against ordinary enemies, in target turns.
@export var ride_turns: int = 3
## Against bosses: an interrupt and this much turn delay instead.
@export var boss_delay: float = 35.0

@export_group("Morale")
## The first draw's coin: percent chance of Panic (else Resolve).
@export var panic_chance: int = 50
## Status the drawing side's opponents get on Panic and on Resolve.
@export var party_panic: StatusData
@export var party_resolve: StatusData
@export var enemy_panic: StatusData
@export var enemy_resolve: StatusData
## A panicking enemy's chance per turn to hesitate (Guard instead).
@export var hesitate_chance: int = 50


const PATH: String = "res://data/weapons/firearm_rules.tres"


static func get_rules() -> FirearmRules:
	if ResourceLoader.exists(PATH):
		return load(PATH) as FirearmRules
	return FirearmRules.new()
