class_name StatBlock
extends Resource
## A set of character stats. Used as base stats in [CharacterData] and as
## equipment modifiers.
##
## Combat names (docs/COMBAT_DESIGN.md): HP = max_health, SP = max_stamina,
## STR = attack, VIT = defense, SPD = speed, TEC = technique (accuracy,
## healing, status application), LCK = luck (criticals, evasion, secondary
## effects). The field names predate the design and stay so saved resources
## keep loading.

## Short labels, in display order, with the field each one reads.
const LABELS: Array[Array] = [
	["HP", &"max_health"], ["SP", &"max_stamina"], ["STR", &"attack"], ["VIT", &"defense"],
	["SPD", &"speed"], ["TEC", &"technique"], ["LCK", &"luck"],
]

@export var max_health: int = 0
@export var max_stamina: int = 0
## STR.
@export var attack: int = 0
## VIT.
@export var defense: int = 0
## SPD.
@export var speed: int = 0
## TEC: accuracy, healing and status application.
@export var technique: int = 0
## LCK: criticals, evasion and secondary effects.
@export var luck: int = 0


## A new block with each stat of [param a] and [param b] added together.
static func sum(a: StatBlock, b: StatBlock) -> StatBlock:
	var total := StatBlock.new()
	total.max_health = a.max_health + b.max_health
	total.max_stamina = a.max_stamina + b.max_stamina
	total.attack = a.attack + b.attack
	total.defense = a.defense + b.defense
	total.speed = a.speed + b.speed
	total.technique = a.technique + b.technique
	total.luck = a.luck + b.luck
	return total


## A new block with every stat set: [code]make(120, 32, 14, 14, 12, 12, 12)[/code].
static func make(hp: int, sp: int, str_: int, vit: int, spd: int, tec: int, lck: int) -> StatBlock:
	var block := StatBlock.new()
	block.max_health = hp
	block.max_stamina = sp
	block.attack = str_
	block.defense = vit
	block.speed = spd
	block.technique = tec
	block.luck = lck
	return block
