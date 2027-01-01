class_name EnemyPoses
extends RefCounted
## Which drawn signature pose each ordinary and challenge enemy strikes, and
## for which of its own moves (source/art/street_poses/README.md,
## docs/bosses/CHALLENGES_ART.md). Art selection only: nothing here adds an
## ability or changes one. Every other move keeps the generic strike.

## Character id -> [pose, the ability ids that wear it].
const SIGNATURES: Dictionary[StringName, Array] = {
	&"placeholder_enemy": [&"shoulder", [&"enemy_special"]],
	&"tough_guy_a": [&"backhand", [&"dev_jab"]],
	&"tough_guy_b": [&"side_kick", [&"big_swing"]],
	&"dev_heavy": [&"slam", [&"dev_haymaker"]],
	&"dev_shot_caller": [&"command", [&"dev_haste", &"dev_slow", &"dev_stun"]],
	&"dev_heckler": [&"taunt", [&"dev_bad_news", &"dev_stare_down", &"dev_flash", &"dev_delay"]],
	&"dev_punk": [&"haymaker", [&"dev_jab"]],
	&"dev_quick": [&"knee", [&"dev_jab"]],
	&"ai_street_punk": [&"haymaker", [&"dev_jab"]],
	&"ai_thug": [&"side_kick", [&"ai_haymaker"]],
	&"ai_enforcer": [&"slam", [&"ai_guard_break"]],
	&"ai_lieutenant": [&"command", [&"dev_haste", &"dev_weaken", &"dev_heal"]],
	&"ai_professional": [&"backhand", [&"dev_jab"]],
	&"retired_boxer": [&"hook", [&"boxer_check_hook"]],
	&"sparring_partner": [&"cross", [&"dev_jab"]],
	&"wrestler_1": [&"tackle", [&"ai_haymaker"]],
	&"wrestler_2": [&"clothesline", [&"ai_haymaker"]],
	&"wrestler_3": [&"elbow", [&"ai_guard_break"]],
	&"wrestling_champion": [&"bear_hug", [&"dev_stun"]],
	&"mastery_whitestone": [&"overhand", [&"ai_haymaker"]],
	&"mastery_flushing_1": [&"side_kick", [&"dev_jab"]],
	&"mastery_flushing_2": [&"body_hook", [&"dev_jab"]],
	&"mastery_flushing_3": [&"roundhouse", [&"dev_jab"]],
	&"mastery_flushing_4": [&"knee", [&"dev_jab"]],
	&"mastery_jackson_heights": [&"hammer", [&"ai_haymaker"]],
	&"mastery_jamaica": [&"uppercut", [&"dev_flurry"]],
	&"mastery_lic": [&"shove", [&"ai_guard_break"]],
}
## The handgun poses. Worn only on an action that is itself a draw or a shot,
## never read off [member CharacterData.carries_handgun].
const FIREARM: Dictionary[StringName, StringName] = {&"armed_punk": &"draw", &"armed_thug": &"aim"}


## The drawn pose [param action] calls for on its enemy actor, or &"".
static func for_action(action: BattleAction) -> StringName:
	var id: StringName = action.actor.state.data.id
	# Hanging back or covering a friend is a guard, whoever does it.
	if action.kind == BattleAction.Kind.FIREARM and action.firearm == &"hesitate":
		return &"guard"
	if action.kind == BattleAction.Kind.SPECIAL and action.ability != null and action.ability.id == &"ai_cover":
		return &"guard"
	if action.kind == BattleAction.Kind.FIREARM:
		return FIREARM.get(id, &"") if action.firearm in [&"draw", &"fire"] else &""
	if action.kind != BattleAction.Kind.SPECIAL or action.ability == null or not SIGNATURES.has(id):
		return &""
	var entry: Array = SIGNATURES[id]
	return entry[0] if (entry[1] as Array).has(action.ability.id) else &""
