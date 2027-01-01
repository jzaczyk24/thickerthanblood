class_name DialoguePortraits
extends RefCounted
## Who has which face in 2002. A level's [DialogueBox] gets [constant PARTY_2002];
## everyone else is known per conversation, so two different people both
## called "Man" or "Clerk" can look different.
##
## A townsperson's portrait is [code]assets/portraits/npc/<actor>_<mood>.png[/code]
## (128 x 128), with [code]neutral[/code] for lines with no mood. Dropping the
## file in is all it takes; until then they speak without one. The request
## list is docs/ART_REQUEST.md.

const NPC_DIR: String = "res://assets/portraits/npc/"
const BROTHERS: String = "res://assets/portraits/brothers/128/"
## The people who keep their faces wherever they speak.
const PARTY_2002: Dictionary[String, String] = {
	"sergio": BROTHERS + "adviser_",
	"alex": BROTHERS + "heir_",
	"darius": "res://assets/portraits/party/128/darius_2002_",
	"tina": "res://assets/portraits/party/128/tina_civilian_",
	"ettore": "res://assets/portraits/prologue/128/ettore_2002_",
	# Also speaks after the exhibition, outside his own conversation.
	"boxer": NPC_DIR + "boxer_",
}
## Dialogue file (no extension) to {speaker, lower case: actor id}.
const CONVERSATIONS: Dictionary[String, Dictionary] = {
	"bodega_counter": {"clerk": "bodega_clerk"},
	"clothing_shop_counter": {"clerk": "clothing_clerk"},
	"pizzeria_counter": {"counter guy": "pizza_counter_guy"},
	"pinche_gato_russo": {"mrs. russo": "mrs_russo"},
	"pinche_gato_pizza_man": {"man": "slice_man"},
	"pinche_gato_driveway": {"man 1": "driveway_man_1", "man 2": "driveway_man_2"},
	"pinche_gato_after_fight": {"man 1": "driveway_man_1"},
	"pinche_gato_old_man": {"old man": "driveway_old_man"},
	"pinche_gato_pippo": {"old man": "driveway_old_man"},
	"whitestone_barber": {"barber": "barber"},
	"whitestone_bulk_pickup": {"crew": "sanitation_crew"},
	"whitestone_communion_kid": {"kid": "communion_kid"},
	"whitestone_communion_mother": {"mother": "communion_mother"},
	"whitestone_deli_counter": {"counter": "deli_counter_guy"},
	"whitestone_juniper_counter": {"counter": "deli_counter_guy"},
	"whitestone_electronics_clerk": {"counter": "electronics_clerk"},
	"whitestone_mechanic": {"mechanic": "mechanic"},
	"whitestone_neighbor": {"neighbor": "porch_neighbor"},
	"whitestone_q14_woman": {"woman": "q14_woman"},
	"whitestone_summit": {"guy": "summit_guy_1"},
	"whitestone_summit_2": {"guy": "summit_guy_2"},
	"whitestone_summit_3": {"guy": "summit_guy_3"},
	"whitestone_wrong_whitestone": {"guy": "lost_driver"},
	"queens_bouncer": {"bouncer": "bouncer"},
	"queens_boxer": {"boxer": "boxer"},
	"queens_darius_storefront": {"next tenant": "next_tenant"},
	"queens_ems_partner": {"partner": "ems_partner"},
	"queens_jamaica_teacher": {"teacher": "jamaica_teacher"},
	"queens_lic_teacher": {"teacher": "lic_teacher"},
	"queens_lic_tenant": {"tenant": "lic_tenant"},
	"queens_lic_tenant_move_1": {"neighbor": "lic_neighbor_1"},
	"queens_lic_tenant_move_2": {"neighbor": "lic_neighbor_2"},
	"queens_lic_tenant_move_3": {"neighbor": "lic_neighbor_3"},
	"queens_promoter": {"promoter": "promoter"},
	"queens_restaurant_owner": {"owner": "restaurant_owner"},
}


## The speaker-to-portrait-prefix map for the conversation in [param source]
## (a dialogue file path); empty for files with no one listed.
static func for_conversation(source: String) -> Dictionary[String, String]:
	var found: Dictionary[String, String] = {}
	var cast: Dictionary = CONVERSATIONS.get(source.get_file().get_basename(), {})
	for speaker: String in cast:
		found[speaker] = NPC_DIR + str(cast[speaker]) + "_"
	return found
