class_name StatBlock
extends Resource
## A set of character stats. Used as base stats in [CharacterData] and,
## later, as equipment modifiers (task 12).

@export var max_health: int = 0
@export var max_stamina: int = 0
@export var attack: int = 0
@export var defense: int = 0
@export var speed: int = 0


## A new block with each stat of [param a] and [param b] added together.
static func sum(a: StatBlock, b: StatBlock) -> StatBlock:
	var total := StatBlock.new()
	total.max_health = a.max_health + b.max_health
	total.max_stamina = a.max_stamina + b.max_stamina
	total.attack = a.attack + b.attack
	total.defense = a.defense + b.defense
	total.speed = a.speed + b.speed
	return total
