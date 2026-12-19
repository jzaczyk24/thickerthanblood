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

@export_group("Escalation")
## Whether a prompted enemy actually draws (James, 2026-12-19: fear,
## aggression, morale and some RNG decide WHETHER an encounter turns into a
## shootout). The chance, in percent:
## draw_base + aggression x aggression_weight% + fear x fear_weight%
## - morale x morale_weight% + the encounter's escalation, within 0..draw_cap.
## An enemy rolls once when first prompted and again only when its fear
## climbs into a higher band, never every turn.
@export var draw_base: int = 0
@export var aggression_weight: int = 40
@export var fear_weight: int = 40
@export var morale_weight: int = 30
@export var draw_cap: int = 75
## Fear bands, in fear points: a new roll needs a higher band than the last.
@export var fear_band: int = 25
## Fear: points per percent of own HP lost (halves), per ally down, when the
## party outnumbers them, and when a party member has a handgun out.
@export var fear_per_hp_lost: int = 50
@export var fear_per_ally_down: int = 15
@export var fear_outnumbered: int = 15
@export var fear_party_armed: int = 20
## Morale: points lost per ally down, while wavering, and gained per rage.
@export var morale_per_ally_down: int = 15
@export var morale_wavering: int = 20
@export var morale_per_rage: int = 10
## Morale while under Panic (lost) and Resolve (set to).
@export var morale_panic: int = 40
@export var morale_resolve: int = 100


const PATH: String = "res://data/weapons/firearm_rules.tres"


static func get_rules() -> FirearmRules:
	if ResourceLoader.exists(PATH):
		return load(PATH) as FirearmRules
	return FirearmRules.new()
