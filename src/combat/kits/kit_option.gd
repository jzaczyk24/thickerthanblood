class_name KitOption
extends RefCounted
## One row of a kit's Signature menu: a style, a contact, the Heat check or
## a standing order, with whether it can be chosen now and why not.

## Shown in the menu.
var label: String = ""
## Shown in the message box while highlighted: cost, effect, cooldown.
var detail: String = ""
var enabled: bool = true
## Why it can't be chosen, when not [member enabled].
var why: String = ""
## A free choice: the turn goes on afterwards (style change, orders).
var free: bool = false
## What it's aimed with ([enum AbilityData.Target]), or -1 for no target.
var target: int = -1
## The move it uses, for targets and the queue preview; may be null.
var ability: AbilityData
## Optional turn order preview: [code]func() -> Array[Combatant][/code].
var preview: Callable


static func make(text: String, info: String, can: bool = true, reason: String = "") -> KitOption:
	var option := KitOption.new()
	option.label = text
	option.detail = info
	option.enabled = can
	option.why = reason
	return option
