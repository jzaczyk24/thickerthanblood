class_name BattleAction
extends RefCounted
## What happened on one turn of a [Battle], for the combat scene to show:
## who did what, and one [BattleAction.Hit] per fighter it reached, plus any
## counters, kit reactions and cut-ins that came with it.

enum Kind {
	ATTACK, SPECIAL, ITEM, GUARD, ESCAPE, STUNNED, FAILED_ESCAPE,
	## A contact answering Alex's call (ability is the call).
	CALL,
	## A character's ultimate.
	ULTIMATE,
	## A free kit choice (style change, standing orders, Heat check): the
	## turn goes on. Never emitted through Battle.action_resolved.
	FREE,
	## Lost to Double or Nothing.
	LOST_TURN,
	## A peaceful resolution (The Sit-Down).
	SURRENDER,
	## Draw, Fire, Reload, Holster, a Taser move, a panicked enemy's
	## hesitation or flight ([member firearm] says which; ADR 0015).
	FIREARM,
	## An enemy announcing a dangerous move it will make next turn, or
	## holding one until the party has answered (ADR 0016).
	WINDUP,
	## A party member starts preparing a charged action (ADR 0037); it goes
	## off on its own when the charge is done. Not an action of its own for
	## kits or enemy minds.
	CHARGE,
}

var kind: Kind
var actor: Combatant
## The fighter chosen (before any interception); null for area moves.
var target: Combatant
## Total health lost by targets (attack, skill) or restored (item, heal).
var amount: int = 0
## Stamina restored by an item.
var stamina_amount: int = 0
## SP the actor got back: 5 for a basic attack that connects, 10 for Guard.
var actor_stamina: int = 0
var ability: AbilityData
var item: ItemData
var hits: Array[Hit] = []
## Fighters knocked out by this action, including by damage over time.
var knocked_out: Array[Combatant] = []
## Healing that no [member hits] entry carries, because it isn't what the
## action did: Tina's Stabilize answering it, regeneration at the end of the
## actor's turn. {"by": Combatant who gave it, "on": Combatant, "amount": int}.
## For counting only: nothing decides or shows anything from it.
var other_healing: Array[Dictionary] = []
## Damage over time taken by the actor at the end of its turn.
var tick_damage: int = 0
## Went off after a charge that was announced on its own (ADR 0037).
var charged: bool = false
## Taken on a bonus action (Double or Nothing).
var bonus: bool = false
## Name to show for an ultimate or a call.
var title: String = ""
## FIREARM actions: &"draw", &"fire", &"reload", &"holster", &"draw_taser",
## &"reload_taser", a Taser move id, &"hesitate", &"flee", &"surrender".
var firearm: StringName = &""
## The first shot's free draws, both sides.
var free_draws: Array[Combatant] = []
## Extra lines for the message box: meter changes, Tina's orders, Heat.
var notes: PackedStringArray = []
## Short words to float over someone on the field, so a counter that worked
## is visible where it happened: {"on": Combatant, "text": String}.
var field_notes: Array[Dictionary] = []
## Portrait cut-ins to play, in order: {"speaker": String, "portrait":
## Texture2D or null, "text": String}. An empty speaker is a stage banner;
## one of Everybody Eats' also has "contact", the [ContactData] arriving.
var cut_ins: Array[Dictionary] = []
## Temporary presentation effects: &"drain_color", &"convoy", &"flash".
var effects: Array[StringName] = []
## Neighborhood backdrops for Made in Queens, in order.
var backdrops: PackedStringArray = []
## Move names flashed in quick succession (Everything Must Go's routine).
var callouts: PackedStringArray = []


class Hit:
	## Who it actually reached (the interceptor, if someone covered).
	var target: Combatant
	## Who struck, when not the action's actor (a counter); else null.
	var by: Combatant
	## Who it was aimed at, when someone stepped in; else null.
	## A Put It on My Tab critical.
	var on_the_tab: bool = false
	## Dread: applied by Cuando Lleguemos a Casa, or its hit landing.
	var dread: bool = false
	## Ettore's Watch, not deliberate cover, put the interceptor there.
	var by_watch: bool = false
	## What kept them at 1 HP when it wasn't a status (the Rosary).
	var saved_note: String = ""
	var intercepted_for: Combatant
	var damage: int = 0
	## Damage split across the move's cosmetic hits.
	var parts: PackedInt32Array = []
	var healed: int = 0
	var stamina: int = 0
	var missed: bool = false
	var critical: bool = false
	var revived: bool = false
	var guarded: bool = false
	var exposed_bonus: bool = false
	var guard_broken: bool = false
	var staggered: bool = false
	var resisted: bool = false
	## A counterattack (no counters of counters).
	var counter: bool = false
	## Dodged outright by You Missed.
	var auto_dodged: bool = false
	## Found a weakness (+25%).
	var weakness: bool = false
	## Finished off at low HP (No Refunds).
	var executed: bool = false
	## Taken out of the fight without a knockout (towed, surrendered).
	var departed: bool = false
	## Knocked out by Tina: out cold, nonlethal (Do No Harm).
	var nonlethal: bool = false
	## Left at 1 HP by an intervention (Emergency Response) from this fighter.
	var saved_by: Combatant
	## Left at 1 HP by a survive-fatal status (Golden Hour).
	var survived: bool = false
	## Item lifted by Five Finger Discount.
	var stolen: ItemData
	## Buff moved to the actor by Hostile Takeover.
	var buff_taken: StatusData
	var statuses_added: Array[StatusData] = []
	var statuses_removed: int = 0
	var work_shift: float = 0.0
	## A charged action or telegraphed move was delayed (ADR 0037).
	var interrupted: bool = false

	func _init(on: Combatant) -> void:
		target = on

	## Who dealt it: [member by], or the action's actor.
	func source(action: BattleAction) -> Combatant:
		return by if by != null else action.actor

	## Did something: connected, healed, changed a status or the queue.
	func landed() -> bool:
		return not missed and (damage > 0 or healed > 0 or stamina > 0 or revived or departed
				or guard_broken or staggered or executed or buff_taken != null or stolen != null
				or not statuses_added.is_empty() or statuses_removed > 0 or work_shift != 0.0)


func _init(action_kind: Kind, by: Combatant, on: Combatant) -> void:
	kind = action_kind
	actor = by
	target = on


func add_hit(hit: Hit) -> Hit:
	hits.append(hit)
	amount += hit.damage + hit.healed
	return hit


## A normal action: a command the actor chose, not a lost turn or a free
## kit choice.
func is_normal() -> bool:
	return kind not in [Kind.STUNNED, Kind.LOST_TURN, Kind.FREE, Kind.ESCAPE, Kind.FAILED_ESCAPE, Kind.CHARGE]
