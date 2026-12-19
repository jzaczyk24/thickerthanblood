class_name AlexKitData
extends KitData
## Alex's kit: Influence (start 2 of 6), a phonebook of six equipped
## contacts out of everyone he knows, and Everybody Eats.

## Everyone Alex can call.
@export var contacts: Array[ContactData] = []
## The six he takes into the fight, by [member ContactData.id], in
## phonebook order.
@export var equipped: Array[StringName] = []
@export var max_equipped: int = 6

@export_group("Influence")
@export var start_influence: int = 2
@export var max_influence: int = 6
## Moves with any of these tags earn Influence when they land.
@export var award_tags: Array[StringName] = [&"command", &"assist", &"negotiation"]
@export var award: int = 1
## The first successful buff theft of the fight earns this instead.
@export var first_theft_award: int = 2

@export_group("Story")
## After Ettore's funeral the calls open differently.
@export var after_funeral: bool = false
@export var before_funeral_line: String = "It's me. My father needs a favor."
@export var after_funeral_line: String = "It's me,"
@export var answer_line: String = "Yeah, kid. Where are you?"

@export_group("Everybody Eats")
@export var eats_line: String = "Yeah. Everybody."
## Relationship progress scales the whole thing: 100 = no bonus.
@export var relationship_percent: int = 100
## The stat boost everyone standing gets.
@export var eats_boost: StatusData
@export var call_portrait: Texture2D
@export var eats_portrait: Texture2D


func create() -> CombatKit:
	return AlexKit.new()


## The equipped contacts, in phonebook order (at most [member max_equipped]).
func get_equipped() -> Array[ContactData]:
	var out: Array[ContactData] = []
	for id_: StringName in equipped:
		for contact: ContactData in contacts:
			if contact.id == id_ and out.size() < max_equipped:
				out.append(contact)
	return out
