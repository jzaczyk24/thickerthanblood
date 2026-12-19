class_name BossKitData
extends KitData
## A boss with several health bars (ADR 0021): its movements in order.
## The boss's own [CharacterData] is the first phase's character; the kit
## swaps in the next one each time the party breaks a bar.

@export var phases: Array[BossPhaseData] = []
## Development only: the movement the fight starts in (the Gantry lab's
## phase selector). Story fights leave it at 0.
@export var start_phase: int = 0
## Development only: the first phase's starting HP, in percent of its bar.
@export_range(1, 100) var start_health_percent: int = 100
@export_group("Portraits")
## Atlases or frame folders for the expression portraits, by side.
## Frame [code]n[/code] is "<prefix><nn>_<name>.png"; see [member left_frames].
@export var left_name: String = ""
@export var right_name: String = ""
## Full paths of the left (hero) and right (boss) portrait frames, indexed
## by beat.
@export var left_frames: PackedStringArray = []
@export var right_frames: PackedStringArray = []


func create() -> CombatKit:
	return BossKit.new()
