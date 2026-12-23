class_name RelationshipMenu
extends ListMenu
## The crew's relationships (ADR 0017): the six pairwise arcs with their
## rank, points and every reward (earned or still to come), Sergio's
## neighborhood training, and whether Thicker Than Blood is open. Opened from
## the item menu. Reads a [Progression]: the saved game's by default.

enum Mode { BONDS, TRAINING }

var mode: Mode = Mode.BONDS
## Whose progress is showing; null uses the saved game's.
var progression: Progression

var _rows: Array = []
## The row the training list was opened from, to come back to.
var _bond_row: int = 0


func get_progression() -> Progression:
	return progression if progression != null else GameState.progression


func open() -> void:
	mode = Mode.BONDS
	_show()


func _physics_process(delta: float) -> void:
	if is_open() and mode == Mode.TRAINING and _guard.take(&"cancel"):
		_leave_training()
		return
	super(delta)


func _leave_training() -> void:
	mode = Mode.BONDS
	_show()
	_select(_bond_row)


func _show() -> void:
	var p: Progression = get_progression()
	var options := PackedStringArray()
	_rows.clear()
	if mode == Mode.BONDS:
		for bond: BondData in Progression.get_bonds():
			var r: int = p.rank(bond.id)
			options.append("%s   rank %d/%d   %s" % [bond.display_name, r, bond.max_rank(),
					"arc complete" if r >= bond.max_rank() else "%d/%d pts" % [p.points(bond.id), bond.rank_points[r]]])
			_rows.append(bond)
		options.append("Sergio's neighborhood training   %d/%d trees" % [p.neighborhoods_completed(), Progression.get_training().size()])
		_rows.append("training")
		options.append("%s   %s" % [Duos.TTB_NAME, "unlocked" if p.all_complete() else "locked (complete all six arcs)"])
		_rows.append("ttb")
		options.append("Close")
		_rows.append("close")
		show_list("Relationships", options, "")
	else:
		for tree: TrainingData in Progression.get_training():
			options.append("%s   %d/%d lessons%s" % [tree.neighborhood, p.training_steps(tree.id), tree.steps,
					"   done" if p.is_trained(tree.id) else ""])
			_rows.append(tree)
		options.append("Back")
		_rows.append("back")
		show_list("Sergio's neighborhood training", options, "")
	_update_footer()


func _select(index: int) -> void:
	super(index)
	if is_open():
		_update_footer()


## What the highlighted row unlocks.
func describe(index: int) -> String:
	if index < 0 or index >= _rows.size():
		return ""
	var p: Progression = get_progression()
	var row: Variant = _rows[index]
	var lines := PackedStringArray()
	if row is BondData:
		var bond: BondData = row
		for reward: RewardData in bond.rewards:
			lines.append("%s R%d %s" % ["[x]" if p.has_reward(reward) else "[ ]", reward.rank, reward.title])
		if bond.get_duo() != null:
			lines.append("Pair attack: %s, %s" % [bond.get_duo().display_name, bond.get_duo().description])
	elif row is TrainingData:
		var tree: TrainingData = row
		lines.append("Teacher: %s" % tree.teacher)
		for reward: RewardData in tree.rewards:
			lines.append("%s %s" % ["[x]" if p.has_reward(reward) else "[ ]", reward.title])
		lines.append("Each finished tree in order adds a Made in Queens hit and backdrop.")
	elif row is String and row == "training":
		lines.append("Lessons from teachers across Queens. Pick to see each tree.")
	elif row is String and row == "ttb":
		lines.append("All four conscious with ultimates ready: one command spends every meter.")
		lines.append("Alex calls backup, Tina prepares the crew, Darius opens, Sergio finishes.")
		var done: int = Progression.get_bonds().filter(func(b: BondData) -> bool: return p.is_complete(b.id)).size()
		lines.append("Arcs complete: %d/%d" % [done, Progression.BOND_IDS.size()])
	return "\n".join(lines)


func _update_footer() -> void:
	set_footer(describe(get_selected()))


func _on_pick(index: int) -> void:
	if index < 0 or index >= _rows.size():
		return
	var row: Variant = _rows[index]
	if row is String:
		match row:
			"training":
				_bond_row = index
				mode = Mode.TRAINING
				_selected = 0
				_show()
			"back":
				_leave_training()
			"close":
				close()
