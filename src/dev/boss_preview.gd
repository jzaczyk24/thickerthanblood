extends Control
## One fight from the Boss Gallery (docs/bosses/BOSS_ART.md): a chapter boss
## render, a Volkov movement, the whole final encounter or a challenge bout.
## The party is a preset's copy, so nothing reaches any save. When the fight
## is over it offers Retry or the way back to the gallery; the pause menu's
## Development page does the same during it.

const Slices: GDScript = preload("res://src/dev/dev_slices.gd")
const SELECT: String = "res://src/dev/dev_select.tscn"
const COMBAT: PackedScene = preload("res://src/combat/combat_scene.tscn")
const FINALE: String = "res://src/levels/gantry/gantry_finale.tscn"
## The chapter renders have no encounter of their own yet: they borrow this
## bout's opponent, numbers and moves unchanged.
const STAND_IN: String = "res://data/enemies/challenges/wrestling_champion.tres"
const OPTIONS: PackedStringArray = ["Retry", "Back to the Boss Gallery"]
const PRESET: StringName = &"main_story"
## For a bout that wants an improvised weapon.
const IMPROVISED: String = "res://data/equipment/weapons/ordinary/steering_wheel_lock.tres"

## Seconds between turns (tests set 0).
static var turn_delay: float = 0.9

var id: StringName = &""
var combat: CombatScene
var finale: GantryFinale

var _menu: PanelContainer
var _menu_text: Label
var _pick: int = 0
var _guard := PressGuard.new()


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	id = Slices.boss_preview
	if Slices.VIKTOR_MOVEMENTS.has(id) or id == Slices.VIKTOR_FULL:
		_start_viktor()
	else:
		_start_fight()


func _start_viktor() -> void:
	finale = (load(FINALE) as PackedScene).instantiate() as GantryFinale
	finale.preset = GantrySetup.load_preset(PRESET)
	finale.start_phase = maxi(Slices.VIKTOR_MOVEMENTS.find(id), 0)
	finale.skip_dialogue = id != Slices.VIKTOR_FULL
	finale.turn_delay = turn_delay
	finale.done.connect(func(_result: StringName) -> void: _ask())
	add_child(finale)


## The encounter behind a preview: a challenge bout's own, or one made here
## for a chapter render.
static func encounter_for(preview: StringName) -> EncounterData:
	var path: String = Slices.challenge_path(preview)
	if path != "":
		return load(path) as EncounterData
	var at: int = Slices.CHAPTER_PREVIEWS.find(preview)
	if at < 0:
		return null
	var boss: CharacterData = (load(STAND_IN) as CharacterData).duplicate() as CharacterData
	boss.id = preview
	boss.display_name = "Boss %d" % (at + 1)
	boss.battle_frames = BossArt.chapter_frames(BossArt.CHAPTER[at])
	boss.portrait = _head(boss.battle_frames)
	boss.battle_sprite_height = 64
	var encounter := EncounterData.new()
	encounter.id = preview
	encounter.enemies = [boss] as Array[CharacterData]
	encounter.friendly = true
	return encounter


## A turn-order face cut from the battle sprite: there is no drawn portrait.
static func _head(frames: SpriteFrames) -> Texture2D:
	var frame: Texture2D = frames.get_frame_texture(&"idle_e", 0)
	var used: Rect2i = frame.get_image().get_used_rect()
	# The face looks left, so it sits toward the left of the figure.
	var face := AtlasTexture.new()
	face.atlas = frame
	face.region = Rect2(used.position.x, used.position.y, 24, 24)
	return face


func _start_fight() -> void:
	var encounter: EncounterData = encounter_for(id)
	if encounter == null:
		_leave()
		return
	var setup: GantrySetup = GantrySetup.build(GantrySetup.load_preset(PRESET))
	var allies: Array[CharacterState] = []
	for member: CharacterState in setup.members.slice(1):
		# The chapter previews bring everyone; a bout brings whom it names.
		if Slices.CHAPTER_PREVIEWS.has(id) or (not encounter.solo and encounter.allies.has(member.data.id)):
			allies.append(member)
	_apply_rules(Challenges.for_encounter(encounter), setup)
	combat = COMBAT.instantiate() as CombatScene
	combat.turn_delay = turn_delay
	combat.backdrop = encounter.backdrop
	combat.setup(encounter.enemies, setup.members[0], setup.bag)
	combat.setup_party(allies, false, false)
	combat.escalation = encounter.escalation
	combat.set(&"_no_items", encounter.no_items)
	combat.finished.connect(func(_outcome: Battle.Outcome) -> void: _ask())
	MusicManager.enter_battle(encounter.music_cue)
	add_child(combat)


## A bout's weapon rule holds in its preview too: bare hands, or something
## improvised in Sergio's hand.
func _apply_rules(challenge: ChallengeData, setup: GantrySetup) -> void:
	if challenge == null:
		return
	var sergio: CharacterState = setup.members[0]
	if challenge.bare_hands:
		sergio.unequip(EquipmentData.Slot.WEAPON)
	if challenge.required_family >= 0:
		var weapon: EquipmentData = load(IMPROVISED)
		setup.party.acquire(weapon)
		setup.party.equip(sergio, weapon, EquipmentData.Slot.WEAPON)


## The fight is over: again, or back.
func _ask() -> void:
	if _menu != null:
		return
	if combat != null:
		combat.process_mode = Node.PROCESS_MODE_DISABLED
	if finale != null:
		finale.process_mode = Node.PROCESS_MODE_DISABLED
	_menu = PanelContainer.new()
	_menu.position = Vector2(220, 130)
	_menu.size = Vector2(200, 0)
	_menu.z_index = 100
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.07, 0.18, 0.97)
	style.border_color = Color.WHITE
	style.set_border_width_all(2)
	style.set_content_margin_all(10)
	_menu.add_theme_stylebox_override(&"panel", style)
	_menu_text = Label.new()
	_menu_text.add_theme_font_size_override(&"font_size", 12)
	_menu.add_child(_menu_text)
	add_child(_menu)
	_guard.arm(&"interact")
	_guard.arm(&"cancel")
	_draw_menu()


func is_asking() -> bool:
	return _menu != null


func get_picked() -> int:
	return _pick


func _draw_menu() -> void:
	var rows := PackedStringArray()
	for i: int in OPTIONS.size():
		rows.append(("> " if i == _pick else "  ") + OPTIONS[i])
	_menu_text.text = "\n".join(rows)


func _physics_process(_delta: float) -> void:
	if _menu == null:
		return
	if Input.is_action_just_pressed(&"move_down") or Input.is_action_just_pressed(&"move_up"):
		_pick = 1 - _pick
		_draw_menu()
	if _guard.take(&"cancel"):
		_leave()
	elif _guard.take(&"interact"):
		if _pick == 0:
			_retry()
		else:
			_leave()


func _retry() -> void:
	_menu.queue_free()
	_menu = null
	_end_music()
	get_tree().change_scene_to_file.call_deferred(Slices.start_boss(id))


func _leave() -> void:
	_end_music()
	Slices.set(&"gallery_return", true)
	get_tree().change_scene_to_file.call_deferred(SELECT)


func _end_music() -> void:
	MusicManager.cancel_transition()
	MusicManager.clear_section_loop()
	MusicManager.cancel_jump()
	MusicManager.stop(0.5)
