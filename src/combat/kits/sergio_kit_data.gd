class_name SergioKitData
extends KitData
## Sergio's kit: four fighting styles with Adaptability (one free style
## change before committing an action) and Made in Queens, filled by four
## marks.

@export var styles: Array[StyleData] = []
@export var starting_style: int = 0
## Progression tree rank per style, 1-3, in [member styles] order.
@export var style_ranks: Array[int] = [1, 1, 1, 1]

@export_group("Made in Queens")
@export var marks_needed: int = 4
@export var start_marks: int = 0
## Neighborhood trees in the order their hits and backdrops play.
@export var neighborhoods: PackedStringArray = ["Whitestone", "Flushing", "Jamaica", "Jackson Heights", "Astoria", "LIC"]
## How many neighborhood trees are complete (0-6).
@export var neighborhoods_completed: int = 0
## Base strike: finds the weakest resistance (a weakness if the target has
## one; else ignores this much VIT).
@export var base_strike_power: int = 200
@export var base_strike_bypass: int = 50
## One hit per completed neighborhood.
@export var neighborhood_power: int = 60
## The finish, with the watch.
@export var watch_power: int = 120
## Stage banner when it starts.
@export var ultimate_banner: String = "Sergio adjusts his watch."
@export var ultimate_portrait: Texture2D
@export var style_portrait: Texture2D


func create() -> CombatKit:
	return SergioKit.new()
