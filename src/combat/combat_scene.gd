class_name CombatScene
extends Control
## The battle screen: up to four party members against any number of
## enemies, the next eight actions along the top with portraits, a command
## menu that previews the turn order as you highlight moves and targets, and
## action feedback, driving a [Battle]. Character kits add the Signature
## menu (styles, phonebook, Heat, orders), the Ultimate, meters in the party
## panel and portrait cut-ins; temporary effects (flashes, a colour drain,
## backdrops, the convoy) stand in until there's animation. Placeholder art
## and layout.
##
## Call [method setup] (and optionally [method setup_party]) before adding
## it to the tree. Otherwise it fights GameState's encounter in progress: it
## settles the fight when it ends ([method GameStateNode.finish_encounter]
## pays there, once), shows the [ResultsScreen], and on leaving changes scene
## to wherever that said. With no encounter it fights the placeholder enemy.
## Emits [signal finished] once the result has been shown and confirmed.

signal finished(outcome: Battle.Outcome)
## A boss fight's overlay is up ([member boss_hud]).
signal boss_hud_ready(hud: BossHud)

enum Mode { WAITING, COMMAND, SKILL, TARGET, ITEM, ENDED, SIGNATURE, PICK, HOLSTER, TEAM }

const MENU_MODES: Array[Mode] = [Mode.COMMAND, Mode.SKILL, Mode.TARGET, Mode.ITEM, Mode.SIGNATURE, Mode.PICK,
		Mode.HOLSTER, Mode.TEAM]
## Made in Queens backdrops, in neighborhood order (temporary colours).
const DISTRICTS: Dictionary[String, Texture2D] = {
	"Whitestone": preload("res://assets/combat/backgrounds/whitestone_150th.png"),
	"Flushing": preload("res://assets/combat/backgrounds/flushing_main.png"),
	"Jamaica": preload("res://assets/combat/backgrounds/jamaica_market.png"),
	"Jackson Heights": preload("res://assets/combat/backgrounds/jackson_heights_roosevelt.png"),
	"Astoria": preload("res://assets/combat/backgrounds/astoria_cafe.png"),
	"LIC": preload("res://assets/combat/backgrounds/lic_gantry.png"),
}
const DRAIN_SHADER: String = """shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_nearest;
void fragment() {
	vec3 c = texture(screen, SCREEN_UV).rgb;
	COLOR = vec4(vec3(dot(c, vec3(0.299, 0.587, 0.114))), 1.0);
}
"""

const DEFAULT_ENEMY: CharacterData = preload("res://data/enemies/placeholder_enemy.tres")
const FRAMES: SpriteFrames = preload("res://assets/placeholder/characters/player_frames.tres")
const SPRITE_SCRIPT: GDScript = preload("res://src/actors/directional_sprite.gd")
const FONT_SIZE: int = 12
const SMALL_FONT: int = 9
const CURSOR: String = "> "
const READY_MARK: String = "READY  "
const ENEMY_TINT := Color(1, 0.55, 0.55)
const HEALTH_COLOR := Color(0.35, 0.85, 0.4)
const STAMINA_COLOR := Color(0.35, 0.65, 1)
const PARTY_COLOR := Color(1, 0.88, 0.45)
const ENEMY_COLOR := Color(1, 0.65, 0.65)
## Keeps enemy names legible over a bright street or a lit floor.
const NAME_OUTLINE := Color(0.04, 0.03, 0.08)
const DIM := Color(0.55, 0.55, 0.62)
const PREVIEW_BORDER := Color(1, 0.8, 0.2)
## Shared commands (docs/COMBAT_DESIGN.md, "Turn order"), in menu order.
const COMMANDS: PackedStringArray = ["Attack", "Skills", "Guard", "Item", "Signature", "Ultimate", "Escape",
		"Holster", "Team"]
## Rows the command, skill, item and target menus show at once.
const MENU_ROWS: int = 4
## Room for a name over one of two enemy columns.
const ENEMY_NAME_WIDTH: float = 68.0
## Turn order strip: one slot per upcoming action.
const QUEUE_SLOT := Vector2(44, 44)
const QUEUE_GAP: int = 4
const PORTRAIT_SIZE := Vector2(32, 32)
## Where party members stand, by slot; enemies stack on the left.
## Status names under each party row.
const STATUS_COLOR := Color(0.78, 0.84, 1.0)
const STATUS_WIDTH: float = 236.0
## How far a damage, healing or note popup floats up.
const POPUP_RISE: float = 16.0
## Words that show a counter worked (Open, Off balance, Ready).
const FIELD_NOTE_COLOR := Color(1.0, 0.85, 0.35)
## ATB gauge colours: filling, full and waiting for a command, charging an
## action, recovering from a heavy move.
const ATB_COLOR := Color(0.7, 0.85, 1.0)
const READY_COLOR := Color(1.0, 0.82, 0.2)
const CHARGE_COLOR := Color(0.8, 0.5, 1.0)
const RECOVER_COLOR := Color(0.38, 0.4, 0.5)
const WINDUP_COLOR := Color(1.0, 0.55, 0.2)
## Most fixed steps one frame may run, so a long hitch can't snowball.
const MAX_STEPS_PER_FRAME: int = 8
## Party battle sheets drawn for the swapped field, where the usual sheet turns
## to face right: Darius's jersey number would read backwards.
const MIRRORED_SHEETS: Dictionary[StringName, SpriteFrames] = {
	&"darius": preload("res://assets/combat/party/darius_mirrored_battle.tres"),
}
const PARTY_SPOTS: Array[Vector2] = [Vector2(470, 150), Vector2(530, 182), Vector2(458, 214), Vector2(518, 246)]

## Seconds each action's message stays up before the next turn. Tests set 0.
@export var turn_delay: float = 0.9
## The battlefield behind everyone. Set before the scene enters the tree
## (the Gantry finale does); otherwise the encounter's backdrop, otherwise
## 150th Street.
@export var backdrop: Texture2D
## Alex's calls play out ([CallStage]) whenever messages are shown at all;
## tests set this to play them with no turn delay.
var stage_calls: bool = false

var battle: Battle
var mode: Mode = Mode.WAITING

var _enemy_data: Array[CharacterData] = []
var _player_state: CharacterState
var _allies: Array[CharacterState] = []
var _can_escape: bool = false
var _terms_possible: bool = false
var _inventory: Inventory
var _rng: RandomNumberGenerator
var _options: PackedStringArray = []
var _enabled: Array[bool] = []
var _selected: int = 0
var _items: Array[ItemData] = []
var _skills: Array[AbilityData] = []
var _targets: Array[Combatant] = []
var _guard := PressGuard.new()
var _finished: bool = false
## Fighting GameState's encounter: the end is settled and paid here.
var _from_map: bool = false
## Where to go once the result is confirmed, and whether the map's music
## comes back (both read before the encounter is cleared).
var _next_scene: String = ""
var _restore_music: bool = true
## Presentations in progress (an action's message, an enemy's turn, the
## opening beat): the clock is frozen while any are.
var _busy: int = 0
## The battle has started and the clock may run.
var _started: bool = false
## Real time not yet spent in whole fixed steps.
var _carry: float = 0.0
## Ready members whose menu was closed with Cancel: the menu doesn't pop
## back up for them until Interact or the switch button asks.
var _held: Array[Combatant] = []
## Who the open command menu belongs to.
var _menu_actor: Combatant
var _blink: float = 0.0
## Wait or Active, and the battle speed (user://settings.cfg).
var settings := CombatSettings.new()
var _clock_label: Label
## What's waiting for a target: &"attack", &"skill" or &"item".
var _pending: StringName = &""
var _pending_skill: AbilityData
var _pending_item: ItemData
## The turn order the strip shows: the forecast, or a preview while choosing.
var _shown_order: Array[Combatant] = []
var _signature: Array[KitOption] = []
var _pending_signature: int = -1
var _pending_target: Combatant
var _buffs: Array[StatusEffect] = []
## What the PICK menu chooses: &"buff" (Hostile Takeover), &"tab" (Put It on
## My Tab's enemy) or &"contact" (the cooling contact I'm Here ticks down).
var _pick_kind: StringName = &"buff"
## PICK rows' explanations, for the message line.
var _pick_lines: PackedStringArray = []
## Who the pending Guard covers (The Walking Stick, Night Shift).
var _pending_cover: Combatant
var _pick_targets: Array[Combatant] = []
var _pick_values: Array[int] = []
## Seconds the next pause waits on top of turn_delay, for cut-ins.
var _extra_wait: float = 0.0
## Every cut-in line shown this fight, for tests: "Speaker: text".
var _cut_in_log: PackedStringArray = []

var _message: Label
var _menu: VBoxContainer
var _menu_title: Label
## Arrows beside the title when the menu has rows above or below.
var _menu_more: Label
var _menu_box: VBoxContainer
var _cursor: Polygon2D
var _sprites: Dictionary[Combatant, Node2D] = {}
## A pose someone holds at rest instead of idle (Sergio's guard in Gantry I).
var _rest_poses: Dictionary[Combatant, StringName] = {}
## Who -> the timer that returns them to rest.
var _pose_timers: Dictionary[Combatant, Tween] = {}
var _breaths: Dictionary[Combatant, Tween] = {}
var _enemy_bars: Dictionary[Combatant, ProgressBar] = {}
var _party_rows: Dictionary[Combatant, Dictionary] = {}
var _queue_panels: Array[PanelContainer] = []
var _background: TextureRect
var _cut_in: PanelContainer
var _cut_in_face: TextureRect
var _cut_in_name: Label
var _cut_in_text: Label
var _drain: ColorRect
var _flash_rect: ColorRect
var _backdrop_label: Label
var _home_backdrop: Texture2D
## The encounter's escalation state and warnings (ADR 0015).
var _escalation_label: Label
## The enemy-mind inspector (development builds).
var show_mind: bool = false
var _mind_panel: PanelContainer
var _mind_label: Label
## Fixes the first draw's coin (the combat lab): [enum Firearms.Morale].
var forced_morale: int = 0
var _enemy_names: Dictionary[Combatant, Label] = {}
## The Holster menu's rows, and which one is waiting for a target.
var _holster: Array[KitOption] = []
var _pending_holster: StringName = &""
## The Team menu: pair attacks ({"bond", "ability", "partner", "why"}) and
## Thicker Than Blood ({"ttb": true, "why"}).
var _team: Array[Dictionary] = []
var _pending_team: Dictionary = {}
## Relationship progress for this fight (story fights: the saved game's).
var progression: Progression
var _convoy: Array[TextureRect] = []
var _convoy_tween: Tween
## Plays Alex's calls over the field.
var _stage: CallStage
## The call being staged, else null, and whether its result is on screen
## yet: until then the HUD keeps what it showed before.
var _staged: BattleAction
var _staged_shown: bool = false
## Actions that resolved behind a staged call (a ready fighter's lost turn).
var _behind_call: Array[BattleAction] = []
## Contacts and lines already staged this fight: repeats are shorter, and
## only a new line stops a skip.
var _seen_contacts: Dictionary[StringName, bool] = {}
var _seen_lines: Dictionary[String, bool] = {}
## The encounter's lean toward a shootout (EncounterData.escalation).
var escalation: int = 0
## The encounter bans items (no-items bouts).
var _no_items: bool = false
## While true the fight waits between turns (a boss's stall report is up).
var held: bool = false
## A boss fight's overlay (ADR 0021), when the fight has a [BossKit].
var boss_hud: BossHud
## The results screen, once a fight from the map has paid something.
var results_screen: ResultsScreen
## Won: leave the music playing (the final battle's cadence plays out).
var keep_music_on_victory: bool = false
## The sides are swapped: a boss whose art faces left stands on the right.
var mirrored_field: bool = false


## Who to fight, with whose health and items. [param rng] makes it repeatable.
func setup(enemies: Array[CharacterData], player_state: CharacterState,
		inventory: Inventory, rng: RandomNumberGenerator = null) -> void:
	_enemy_data = enemies
	_player_state = player_state
	_inventory = inventory
	_rng = rng


## The rest of the party (up to three), whether Escape is allowed and
## whether The Sit-Down's terms are possible.
func setup_party(allies: Array[CharacterState], can_escape: bool = false, terms_possible: bool = false) -> void:
	_allies = allies
	_can_escape = can_escape
	_terms_possible = terms_possible


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	FadeIn.over(self)
	var pause := PauseMenu.new()
	# Esc is also cancel, which steps back out of a submenu first.
	pause.allowed = func() -> bool:
		return mode == Mode.COMMAND or not Input.is_action_pressed(&"cancel")
	add_child(pause)
	if _enemy_data.is_empty() and GameState.encounter != null:
		# Started from the map: go back there (or to game over) afterwards.
		setup(GameState.encounter.enemies, GameState.player, GameState.inventory)
		_terms_possible = GameState.encounter.terms_possible
		_no_items = GameState.encounter.no_items
		escalation = GameState.encounter.escalation
		_allies = GameState.get_encounter_allies(GameState.encounter)
		progression = GameState.progression
		_from_map = true
		# Equipment stays put until the fight is over.
		GameState.party.locked = true
		finished.connect(_leave)
		MusicManager.enter_battle(GameState.encounter.music_cue)
	elif _enemy_data.is_empty():
		setup([DEFAULT_ENEMY] as Array[CharacterData], GameState.player, GameState.inventory)
	var states: Array[CharacterState] = []
	for data: CharacterData in _enemy_data:
		states.append(CharacterState.new(data))
	battle = Battle.new(_player_state, states, _inventory, _rng, _allies)
	battle.can_escape = _can_escape
	battle.terms_possible = _terms_possible
	battle.items_allowed = not _no_items
	battle.progression = progression
	# The scene owns time (ADR 0037): it feeds the clock in fixed steps.
	battle.realtime = true
	settings.load_settings()
	_build()
	battle.action_resolved.connect(_on_action)
	battle.ended.connect(_on_ended)
	battle.turn_started.connect(_on_turn_started)
	battle.charge_changed.connect(_on_charge_changed)
	_guard.arm(&"interact")
	_guard.arm(&"cancel")
	_show_message("")
	_start.call_deferred()


func _start() -> void:
	await _pause()
	battle.start()
	battle.firearms.forced_morale = forced_morale as Firearms.Morale
	battle.firearms.escalation_bias = escalation
	_attach_boss_hud()
	_started = true
	_settle()


## The Gantry overlay, if an enemy's kit is a multi-phase boss.
func _attach_boss_hud() -> void:
	for enemy: Combatant in battle.enemies:
		if enemy.kit is BossKit and boss_hud == null:
			boss_hud = BossHud.new()
			add_child(boss_hud)
			boss_hud.setup(self, enemy.kit as BossKit)
			boss_hud.start_music()
			(enemy.kit as BossKit).phase_changed.connect(_on_boss_phase.bind(enemy))
			_on_boss_phase((enemy.kit as BossKit).phase, enemy)
			boss_hud_ready.emit(boss_hud)


## Changes the battlefield for the rest of the fight.
func set_backdrop(texture: Texture2D) -> void:
	_home_backdrop = texture
	_background.texture = texture


## A new movement: the boss wears that movement's sheet (Volkov comes apart
## across Gantry's three), and Sergio settles a step further each time:
## guard up and quick breaths in I, his stance in II, slow and even in III.
func _on_boss_phase(index: int, boss: Combatant) -> void:
	var movement: Texture2D = (boss.kit as BossKit).boss().phases[index].backdrop
	if movement != null:
		set_backdrop(movement)
	var sprite: AnimatedSprite2D = _sprites.get(boss) as AnimatedSprite2D
	var frames: SpriteFrames = BossArt.frames_for(boss.state.data)
	if sprite != null and frames != null and sprite.sprite_frames != frames:
		sprite.sprite_frames = frames
		sprite.modulate = Color.WHITE
		sprite.set(&"_direction", -1)
		sprite.call(&"clear_pose")
		sprite.call(&"show_state", Direction8.EAST, false)
	for member: Combatant in battle.party:
		if member.kit is SergioKit:
			set_calm(member, index)


## How settled [param who] looks: 0 tense (guard held at rest, fast breath),
## 1 steady, 2 calm (slow breath). Gantry's movements drive it for Sergio.
func set_calm(who: Combatant, level: int) -> void:
	if level <= 0:
		_rest_poses[who] = &"guard"
	else:
		_rest_poses.erase(who)
	_rest(who)
	var sprite: AnimatedSprite2D = _sprites.get(who) as AnimatedSprite2D
	if sprite == null:
		return
	if _breaths.has(who) and _breaths[who].is_valid():
		_breaths[who].kill()
	var base: float = -_sprite_height(who) / 2.0
	sprite.offset.y = base
	if not is_inside_tree():
		return
	var half: float = [0.45, 0.8, 1.3][clampi(level, 0, 2)]
	var breath: Tween = create_tween().set_loops()
	breath.tween_property(sprite, ^"offset:y", base - 1.0, half).set_trans(Tween.TRANS_SINE)
	breath.tween_property(sprite, ^"offset:y", base, half).set_trans(Tween.TRANS_SINE)
	_breaths[who] = breath


## The rest pose [param who] holds now (&"" for idle). For tests.
func get_rest_pose(who: Combatant) -> StringName:
	return _rest_poses.get(who, &"")


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_F6 and OS.is_debug_build():
		show_mind = not show_mind
		_refresh_mind()


## Development inspector (F6 in debug builds): each enemy's tier, job,
## recognized patterns and the scores behind its last decision.
func _refresh_mind() -> void:
	if _mind_panel == null:
		return
	_mind_panel.visible = show_mind and battle != null and battle.mind != null
	if not _mind_panel.visible:
		return
	var lines := PackedStringArray(["ENEMY MINDS (F6)"])
	for enemy: Combatant in battle.enemies:
		lines.append_array(battle.mind.explain(enemy))
	_mind_label.text = "\n".join(lines)


func _physics_process(delta: float) -> void:
	var pick: bool = _guard.take(&"interact")
	var back: bool = _guard.take(&"cancel")
	_blink += delta
	match mode:
		Mode.ENDED:
			if pick:
				confirm()
			elif results_screen != null:
				results_screen.page_from_input()
		Mode.WAITING:
			if _staged != null and not held and (pick or back):
				# Interact: the next beat. Cancel: straight to the result.
				_stage.skip(back, turn_delay * 1000.0)
			elif pick and _busy == 0 and _started:
				reopen_menu()
			elif Input.is_action_just_pressed(&"battle_switch") and _busy == 0 and _started:
				switch_member()
		Mode.COMMAND, Mode.SKILL, Mode.TARGET, Mode.ITEM, Mode.SIGNATURE, Mode.PICK, Mode.HOLSTER, Mode.TEAM:
			if Input.is_action_just_pressed(&"move_down"):
				_select(wrapi(_selected + 1, 0, _options.size()))
			elif Input.is_action_just_pressed(&"move_up"):
				_select(wrapi(_selected - 1, 0, _options.size()))
			elif Input.is_action_just_pressed(&"battle_switch"):
				switch_member()
			if pick:
				_pick(_selected)
			elif back:
				if mode == Mode.COMMAND:
					hold()
				else:
					_back()
	_stage.advance(delta * 1000.0)
	tick(delta)


# ---- the ATB clock ----------------------------------------------------------

## Spends [param delta] real seconds: whole fixed steps of the battle clock
## (CombatSettings.FIXED_STEP each, never more than MAX_STEPS_PER_FRAME a
## frame), so the frame rate never changes what the battle sees. Nothing
## runs while the clock is frozen (see [method is_clock_running]).
func tick(delta: float) -> void:
	if not is_clock_running():
		_carry = 0.0
	else:
		_carry += delta
		var wanted: int = int(_carry / CombatSettings.FIXED_STEP + 0.000001)
		var steps: int = mini(wanted, MAX_STEPS_PER_FRAME)
		_carry = 0.0 if wanted > MAX_STEPS_PER_FRAME else maxf(_carry - steps * CombatSettings.FIXED_STEP, 0.0)
		for i: int in steps:
			if not is_clock_running():
				_carry = 0.0
				break
			_step_clock()
	_settle_after_clock()


## Runs the clock to its next stop (a menu opening in Wait mode, an enemy
## due, a presentation, the end) without waiting for real time: for tests,
## the lab and bots. At most [param max_steps] fixed steps.
func fast_forward(max_steps: int = 2000) -> void:
	for i: int in max_steps:
		if not is_clock_running():
			break
		_step_clock()
	_carry = 0.0
	_settle_after_clock()


## One fixed step: the battle clock moves a constant amount, stopping at
## each event and carrying on with what is left unless the event froze it.
func _step_clock() -> void:
	var left: float = settings.units_per_step()
	for i: int in 16:
		if left <= 0.000001 or not is_clock_running():
			return
		var used: float = battle.advance(left)
		if used <= 0.0:
			return
		left -= used


## True while battle time passes. Frozen during any presentation, a held
## fight, the end, an enemy waiting to act, and (in Wait mode) while a
## command menu is open or about to open.
func is_clock_running() -> bool:
	if battle == null or not _started or battle.is_over() or _busy > 0 or held or _finished \
			or mode == Mode.ENDED:
		return false
	if battle.is_enemy_turn():
		return false
	if settings.mode == CombatSettings.Mode.WAIT and (mode in MENU_MODES or _next_menu_member() != null):
		return false
	return true


## True while the clock is stopped only because a menu is up in Wait mode.
func is_waiting_for_command() -> bool:
	return settings.mode == CombatSettings.Mode.WAIT and mode in MENU_MODES


## The text of the top-corner clock indicator: WAIT while a Wait-mode menu
## holds the clock, ACTIVE in Active mode, else nothing.
func get_clock_indicator() -> String:
	return _clock_label.text if _clock_label != null else ""


func set_mode(new_mode: CombatSettings.Mode) -> void:
	settings.mode = new_mode
	settings.save_settings()
	_update_clock_label()


func set_battle_speed(speed: int) -> void:
	settings.battle_speed = clampi(speed, CombatSettings.MIN_SPEED, CombatSettings.MAX_SPEED)
	settings.save_settings()


## Real time only moves the clock through [method tick]; this is what's
## left to do after: keep the open menu honest, open one for a ready
## member, redraw the gauges.
func _settle_after_clock() -> void:
	if battle == null or not _started:
		return
	if mode in MENU_MODES and (battle.is_over() or not battle.is_player_turn()
			or battle.get_current_actor() != _menu_actor):
		_hide_menu()
	_settle()
	_update_atb_hud()


## A presentation is over (or the fight begins): open the command menu for
## the next ready member who isn't being held.
func _settle() -> void:
	if _busy == 0:
		_try_open_menu()
	_update_clock_label()


## The ready member whose menu should open: the one already picked, else
## the first ready one, skipping those the player held. Null if none.
func _next_menu_member() -> Combatant:
	if battle == null or battle.is_over():
		return null
	var ready: Array[Combatant] = battle.ready_party
	_held = _held.filter(func(m: Combatant) -> bool: return ready.has(m))
	var current: Combatant = battle.get_current_actor()
	if current != null and ready.has(current) and not _held.has(current):
		return current
	for member: Combatant in ready:
		if not _held.has(member):
			return member
	return null


func _try_open_menu() -> void:
	if _busy > 0 or held or not _started or mode != Mode.WAITING or _finished or battle.is_over() \
			or battle.is_enemy_turn():
		return
	var who: Combatant = _next_menu_member()
	if who == null:
		return
	if battle.get_current_actor() != who and not battle.select(who):
		return
	_show_commands()


## Cancel on the top command menu: closes it and lets time run with the
## member still ready (Interact brings the menu back).
func hold() -> void:
	if mode != Mode.COMMAND:
		return
	var who: Combatant = _actor()
	if who != null and not _held.has(who):
		_held.append(who)
	_hide_menu()
	if who != null:
		_show_message("%s holds." % who.get_display_name())
	_refresh()


## Interact with no menu open: the command menu for the member now ready.
func reopen_menu() -> void:
	if _busy > 0 or not _started or mode != Mode.WAITING or battle.is_over() or battle.is_enemy_turn():
		return
	var who: Combatant = _actor()
	if who == null or not battle.ready_party.has(who):
		if battle.ready_party.is_empty():
			return
		who = battle.ready_party[0]
		if not battle.select(who):
			return
	_held.erase(who)
	_show_commands()


## Picks the next ready party member to command (battle_switch) and redraws
## the menu for them, from its top.
func switch_member() -> void:
	var ready: Array[Combatant] = battle.ready_party
	if _busy > 0 or not _started or battle.is_over() or battle.is_enemy_turn() or ready.size() < 2 \
			or not (mode == Mode.WAITING or mode in MENU_MODES):
		return
	var at: int = ready.find(_actor())
	var next: Combatant = ready[wrapi(at + 1, 0, ready.size())]
	if not battle.select(next):
		return
	_held.erase(next)
	_show_commands()
	_refresh()


## Menu choices showing now, in order.
func get_options() -> PackedStringArray:
	return _options


func get_message() -> String:
	return _message.text


## Picks option [param index] in whatever menu is showing, as if chosen with
## the cursor.
func choose(index: int) -> void:
	if mode in MENU_MODES and index >= 0 and index < _options.size():
		_select(index)
		_pick(index)


## Moves the cursor to [param index] without choosing, as hovering does: the
## turn order previews it.
func highlight(index: int) -> void:
	if index >= 0 and index < _options.size():
		_select(index)


## Cut-in lines shown so far this fight, as "Speaker: text" (stage
## banners have no speaker).
func get_cut_in_log() -> PackedStringArray:
	return _cut_in_log


## Who the turn order strip shows, soonest first (whoever is acting first).
func get_turn_order_names() -> PackedStringArray:
	var names: PackedStringArray = []
	for who: Combatant in _shown_order:
		names.append(who.get_display_name())
	return names


## True while the strip shows a highlighted move's preview rather than the
## plain forecast.
func is_previewing() -> bool:
	return _shown_order != battle.get_turn_order() if battle != null and not battle.is_over() else false


## A confirm on the result: the first one finishes revealing it, a fresh one
## after that leaves.
func confirm() -> void:
	if mode != Mode.ENDED or _finished:
		return
	if results_screen != null and not results_screen.is_revealed():
		results_screen.complete_reveal()
		return
	_finished = true
	finished.emit(battle.outcome)


## Settles a fight from the map, once, as soon as it has ended and before
## anything is shown: the payment is GameState's, and the screen only reads
## the record it wrote.
func _settle_fight(outcome: Battle.Outcome) -> void:
	_restore_music = GameState.encounter == null or GameState.encounter.restore_music_after
	GameState.last_battle = {"items_used": battle.items_used, "counters": battle.counters_landed,
			"turns": battle.turn_count, "peaceful": battle.peaceful}
	_next_scene = GameState.finish_encounter(outcome == Battle.Outcome.VICTORY) \
			if outcome != Battle.Outcome.ESCAPED else GameState.leave_encounter()
	var results: BattleResults = GameState.take_results()
	# A loss or an escape that earned nothing keeps its own message.
	if results == null or not (results.is_win() or ResultsScreen.earned_anything(results)):
		return
	results_screen = ResultsScreen.new()
	results_screen.name = "Results"
	results_screen.z_index = 20
	results_screen.reveal_seconds = 0.0 if turn_delay <= 0.0 else ResultsScreen.REVEAL_SECONDS
	add_child(results_screen)
	# Challenge lines play in the level (Challenges.pending): not twice.
	results_screen.show_results(results, battle.victory_notes, Challenges.pending)


## The ordinary win cue over the battle music, as Results opens. The final
## battle keeps its own cadence or silence. The field music saved when the
## fight began is untouched, so leaving restores it exactly, and nothing waits
## on the cue. A cue that isn't in the soundtrack is skipped.
func _play_victory_cue() -> void:
	var key: StringName = MusicManager.config.victory_cue
	if keep_music_on_victory or not _restore_music or MusicManager.manifest.get_cue(key) == null:
		return
	MusicManager.play_then(key, MusicManager.config.victory_bed_cue, MusicManager.config.victory_cue_fade,
			MusicManager.config.victory_cue_volume_db)


func _leave(outcome: Battle.Outcome) -> void:
	GameState.party.locked = false
	var won: bool = outcome == Battle.Outcome.VICTORY
	if _next_scene.is_empty():
		_settle_fight(outcome)
	# Before the scene changes, so a loss goes straight to the Game Over cue
	# and exploration music is never heard in between.
	if won and keep_music_on_victory:
		MusicManager.clear_overrides()
	else:
		MusicManager.end_battle(won or outcome == Battle.Outcome.ESCAPED, _restore_music)
	get_tree().change_scene_to_file.call_deferred(_next_scene)


# ---- menus ----------------------------------------------------------------

func _actor() -> Combatant:
	return battle.get_current_actor()


func _pick(index: int) -> void:
	if index < _enabled.size() and not _enabled[index]:
		_show_message(_why_disabled(index))
		return
	match mode:
		Mode.COMMAND:
			match index:
				0:
					_choose_target(&"attack", battle.get_living_enemies())
				1:
					_show_skills()
				2:
					var covers: Array[Combatant] = battle.get_guard_cover_targets()
					if covers.is_empty():
						battle.guard()
					else:
						_choose_target(&"guard", ([_actor()] as Array[Combatant]) + covers)
				3:
					_show_items()
				4:
					_show_signature()
				5:
					if battle.get_ultimate_targets().is_empty():
						battle.use_ultimate()
					else:
						_choose_target(&"ultimate", battle.get_ultimate_targets())
				6:
					battle.escape()
				7:
					_show_holster()
				8:
					_show_team()
		Mode.TEAM:
			if index >= _team.size():
				return
			_pending_team = _team[index]
			if _pending_team.has("ttb"):
				_choose_target(&"team", battle.get_living_enemies())
			else:
				var move: AbilityData = _pending_team["ability"]
				if move.is_single_target():
					_choose_target(&"team", Duos.targets(battle, _pending_team["bond"]))
				else:
					battle.use_duo((_pending_team["bond"] as BondData).id)
		Mode.HOLSTER:
			if index >= _holster.size():
				return
			var option: KitOption = _holster[index]
			var id_: StringName = option.ability.effect
			if option.target >= 0:
				_pending_holster = id_
				_choose_target(&"holster", battle.get_holster_targets(id_))
			else:
				battle.use_holster(id_)
		Mode.SKILL:
			if index >= _skills.size():
				return
			var skill: AbilityData = _skills[index]
			var why: String = battle.why_not(skill)
			if why != "":
				_show_message(why)
				return
			_pending_skill = skill
			if skill.is_single_target():
				_choose_target(&"skill", battle.get_targets(skill))
			else:
				battle.use_skill(skill)
		Mode.TARGET:
			_act(_targets[index])
		Mode.SIGNATURE:
			if index >= _signature.size():
				return
			var option: KitOption = _signature[index]
			_pending_signature = index
			if option.free:
				var result: BattleAction = battle.use_signature(index)
				if result != null:
					_show_signature(index)
					_show_message(" ".join(result.notes))
					_refresh()
			elif option.target >= 0 and Battle._is_single(option.target):
				_choose_target(&"signature", battle.get_signature_targets(index))
			else:
				battle.use_signature(index)
		Mode.PICK:
			match _pick_kind:
				&"contact":
					battle.guard(_pending_cover, _pick_values[index] if index < _pick_values.size() else -1)
				&"tab":
					battle.use_skill(_pending_skill, _pending_target, index)
				_:
					battle.use_skill(_pending_skill, _pending_target, index)
		Mode.ITEM:
			if index >= _items.size():
				return
			var item: ItemData = _items[index]
			_pending_item = item
			var targets: Array[Combatant] = battle.get_item_targets(item).filter(
					func(c: Combatant) -> bool: return item.would_help(c.state))
			if targets.is_empty():
				_show_message("Not needed right now.")
			elif targets.size() == 1 and targets[0] == _actor():
				_act(targets[0], &"item")
			else:
				_choose_target(&"item", targets)


func _why_disabled(index: int) -> String:
	if mode == Mode.SKILL and index < _skills.size():
		return battle.why_not(_skills[index])
	if mode == Mode.SIGNATURE and index < _signature.size():
		return _signature[index].why
	if mode == Mode.HOLSTER and index < _holster.size():
		return _holster[index].why
	if mode == Mode.TEAM and index < _team.size():
		return _team[index]["why"]
	if mode != Mode.COMMAND:
		return "Not now."
	match index:
		3:
			return "No items in this fight."
		4:
			return "No signature moves."
		5:
			return battle.why_no_ultimate()
		6:
			return "Can't escape this fight."
		7:
			return "Nothing in the holster."
		8:
			return "No pair attacks unlocked."
	return "Not now."


func _choose_target(command: StringName, targets: Array[Combatant]) -> void:
	_pending = command
	if targets.size() == 1:
		_act(targets[0])
		return
	_targets = targets
	var names := PackedStringArray()
	for target: Combatant in targets:
		names.append(_target_label(target))
	_show_menu(Mode.TARGET, "Target", names)


func _act(target: Combatant, command: StringName = &"") -> void:
	match command if command != &"" else _pending:
		&"skill":
			if _pending_skill.effect == &"hostile_takeover" and target.get_buffs().size() > 1:
				_show_pick(target)
			elif _pending_skill.effect == &"put_on_my_tab" and battle.get_living_enemies().size() > 1:
				_show_tab_pick(target)
			else:
				battle.use_skill(_pending_skill, target)
		&"guard":
			_guard_with_cover(target)
		&"signature":
			battle.use_signature(_pending_signature, target)
		&"ultimate":
			battle.use_ultimate(target)
		&"holster":
			battle.use_holster(_pending_holster, target)
		&"team":
			if _pending_team.has("ttb"):
				battle.use_thicker_than_blood(target)
			else:
				battle.use_duo((_pending_team["bond"] as BondData).id, target)
		&"item":
			if battle.use_item(_pending_item, target) == null:
				_show_message("Not needed right now.")
		_:
			battle.attack(target)


func _back() -> void:
	if mode == Mode.PICK and _pick_kind == &"contact":
		_show_commands()
	elif (mode == Mode.TARGET and _pending == &"skill") or mode == Mode.PICK:
		_show_skills()
	elif mode == Mode.TARGET and _pending == &"signature":
		_show_signature(_pending_signature)
	elif mode == Mode.TARGET and _pending == &"item":
		_show_items()
	elif mode == Mode.TARGET and _pending == &"holster":
		_show_holster()
	elif mode == Mode.TARGET and _pending == &"team":
		_show_team()
	else:
		_show_commands()


func _show_commands() -> void:
	var names: PackedStringArray = COMMANDS.duplicate()
	if battle.get_signature_name() != "":
		names[4] = battle.get_signature_name()
	if battle.get_ultimate_name() != "":
		names[5] = battle.get_ultimate_name()
	var enabled: Array[bool] = [true, not _actor().get_skills().is_empty(), true, battle.items_allowed,
			not battle.get_signature_options().is_empty(), battle.why_no_ultimate() == "", battle.can_escape,
			not battle.get_holster_options().is_empty(), not _team_options().is_empty()]
	_show_menu(Mode.COMMAND, _actor().get_display_name(), names, enabled)


func _show_skills() -> void:
	_skills = _actor().get_skills()
	var names := PackedStringArray()
	var enabled: Array[bool] = []
	for skill: AbilityData in _skills:
		names.append("%s  %d SP  %s" % [skill.display_name, _actor().cost_of(skill), AbilityData.weight_name(skill.weight)[0]])
		enabled.append(battle.why_not(skill) == "")
	_show_menu(Mode.SKILL, "Skills", names, enabled)


## The kit's Signature menu; [param keep] keeps the cursor on that row.
func _show_signature(keep: int = 0) -> void:
	_signature = battle.get_signature_options()
	var names := PackedStringArray()
	var enabled: Array[bool] = []
	for option: KitOption in _signature:
		names.append(option.label)
		enabled.append(option.enabled)
	_show_menu(Mode.SIGNATURE, battle.get_signature_name(), names, enabled)
	if keep > 0 and keep < names.size():
		_select(keep)


## The Holster slot: draw, fire, reload, holster, Taser moves.
func _show_holster() -> void:
	_holster = battle.get_holster_options()
	var names := PackedStringArray()
	var enabled: Array[bool] = []
	for option: KitOption in _holster:
		names.append(option.label)
		enabled.append(option.enabled)
	_show_menu(Mode.HOLSTER, "Holster", names, enabled)


func _team_options() -> Array[Dictionary]:
	var out: Array[Dictionary] = battle.get_duo_options()
	if battle.progression != null and battle.progression.all_complete():
		out.append({"ttb": true, "why": battle.why_no_thicker_than_blood()})
	return out


## Pair attacks and Thicker Than Blood (ADR 0017).
func _show_team() -> void:
	_team = _team_options()
	var names := PackedStringArray()
	var enabled: Array[bool] = []
	for option: Dictionary in _team:
		if option.has("ttb"):
			names.append(Duos.TTB_NAME + "  (all four meters)")
		else:
			names.append("%s  (with %s)" % [(option["ability"] as AbilityData).display_name,
					(option["partner"] as Combatant).get_display_name()])
		enabled.append(option["why"] == "")
	_show_menu(Mode.TEAM, "Team", names, enabled)


## The cost line and forecast for a Team option.
func _team_preview(option: Dictionary, target: Combatant) -> Array[Combatant]:
	if option.has("ttb"):
		_show_message("%s: every meter spent. Alex calls backup, Tina prepares the crew, Darius opens, Sergio finishes. %s"
				% [Duos.TTB_NAME, option["why"]])
		return battle.preview_turn_order(TurnTimeline.HEAVY)
	var move: AbilityData = option["ability"]
	var partner: Combatant = option["partner"]
	_show_message("%s: uses %s's turn and delays %s by %d. %s %s" % [move.display_name, _actor().get_display_name(),
			partner.get_display_name(), int(Duos.PARTNER_DELAY), move.description, option["why"]])
	return battle.preview_turn_order(move.get_recovery(), move, target, TurnTimeline.FORECAST_LENGTH,
			{partner: Duos.PARTNER_DELAY})


## Which of [param target]'s buffs Hostile Takeover takes.
func _show_pick(target: Combatant) -> void:
	_pick_kind = &"buff"
	_pending_target = target
	_buffs = target.get_buffs()
	var names := PackedStringArray()
	_pick_lines = PackedStringArray()
	for effect: StatusEffect in _buffs:
		names.append(effect.describe())
		_pick_lines.append("Take %s." % effect.describe())
	_show_menu(Mode.PICK, "Take which?", names)


## Put It on My Tab: which enemy [param ally]'s guaranteed critical is for.
func _show_tab_pick(ally: Combatant) -> void:
	_pick_kind = &"tab"
	_pending_target = ally
	_pick_targets = battle.get_living_enemies()
	var names := PackedStringArray()
	_pick_lines = PackedStringArray()
	for foe: Combatant in _pick_targets:
		names.append(_target_label(foe))
		_pick_lines.append("%s's next hit on %s is a guaranteed critical. %s" % [ally.get_display_name(),
				foe.get_display_name(), _actor().kit.skill_note(_pending_skill) if _actor().kit != null else ""])
	_show_menu(Mode.PICK, "On whose tab?", names)


## Guard, covering [param target] (the guard himself: no cover). Alex then
## names a cooling contact for I'm Here, if any is cooling.
func _guard_with_cover(target: Combatant) -> void:
	var cover: Combatant = null if target == _actor() else target
	var alex: AlexKit = _actor().kit as AlexKit
	if cover == null or alex == null or alex.get_cooling().is_empty():
		battle.guard(cover)
		return
	_pick_kind = &"contact"
	_pending_cover = cover
	_pick_values = []
	_pick_lines = PackedStringArray()
	var names := PackedStringArray()
	var contacts: Array[ContactData] = alex.kit().get_equipped()
	var cooling: Dictionary[int, int] = alex.get_cooling()
	for i: int in cooling:
		_pick_values.append(i)
		names.append("%s  %d -> %d" % [contacts[i].ability.display_name, cooling[i], cooling[i] - 1])
		_pick_lines.append("If Alex takes the hit: +1 Influence and %s is ready %s." % [contacts[i].contact_name,
				"now" if cooling[i] == 1 else "in %d turns" % (cooling[i] - 1)])
	_show_menu(Mode.PICK, "I'm Here: tick which?", names)


func _show_items() -> void:
	_items = _inventory.get_items().filter(func(item: ItemData) -> bool: return item.usable_in_combat)
	var names := PackedStringArray()
	for item: ItemData in _items:
		names.append("%s   x%d" % [item.display_name, _inventory.get_count(item)])
	if names.is_empty():
		names.append("(nothing)")
	_show_menu(Mode.ITEM, "Items", names)


func _show_menu(menu_mode: Mode, title: String, options: PackedStringArray, enabled: Array[bool] = []) -> void:
	mode = menu_mode
	_menu_actor = battle.get_current_actor()
	_menu_title.text = title
	_options = options
	_enabled = enabled
	_select(0)
	_menu_box.visible = true
	_guard.arm(&"interact")
	_guard.arm(&"cancel")
	_update_clock_label()


func _hide_menu() -> void:
	mode = Mode.WAITING
	_menu_actor = null
	_menu_box.visible = false
	_cursor.visible = false
	_update_clock_label()


func _select(index: int) -> void:
	_selected = index
	for child: Node in _menu.get_children():
		child.free()
	var first: int = clampi(_selected - MENU_ROWS + 1, 0, maxi(_options.size() - MENU_ROWS, 0))
	for i: int in range(first, mini(first + MENU_ROWS, _options.size())):
		var row := _label(Color.WHITE if i >= _enabled.size() or _enabled[i] else DIM)
		row.text = (CURSOR if i == _selected else "  ") + _options[i]
		row.clip_text = true
		row.custom_minimum_size = Vector2(230, 0)
		_menu.add_child(row)
	var more := PackedStringArray()
	if first > 0:
		more.append("↑")
	if first + MENU_ROWS < _options.size():
		more.append("↓")
	_menu_more.text = "" if more.is_empty() else " ".join(more) + " more"
	_preview()


## Shows what the highlighted option would do to the turn order, and who a
## highlighted target is.
func _preview() -> void:
	_cursor.visible = false
	if not battle.is_player_turn():
		_show_order(battle.get_turn_order(), false)
		return
	var order: Array[Combatant] = battle.get_turn_order()
	match mode:
		Mode.COMMAND:
			if _selected == 0:
				order = battle.preview_turn_order(battle.attack_recovery())
				var weapon: EquipmentData = _actor().state.get_weapon() if _actor().is_party() else null
				var names: PackedStringArray = battle.passives_for(null)
				_show_message("Attack with %s.%s" % [weapon.display_name if weapon != null else "bare hands",
						(" Applies: " + ", ".join(names) + ".") if not names.is_empty() else ""])
			elif _selected in [2, 3]:
				order = battle.preview_turn_order(TurnTimeline.STANDARD)
			elif _selected == 5 and battle.get_ultimate_name() != "":
				var why: String = battle.why_no_ultimate()
				_show_message("%s: %s%s" % [battle.get_ultimate_name(), _actor().kit.data.ultimate_description,
						"" if why == "" else " " + why])
		Mode.SKILL:
			if _selected < _skills.size():
				var skill: AbilityData = _skills[_selected]
				var targets: Array[Combatant] = battle.get_targets(skill)
				order = battle.preview_turn_order(skill.get_recovery(), skill,
						targets[0] if skill.is_single_target() and not targets.is_empty() else null)
				var text: String = "%s: %s" % [skill.display_name, skill.description]
				var exempt := PackedStringArray()
				for who: Combatant in battle.get_exceptions(skill):
					exempt.append(who.get_display_name())
				if not exempt.is_empty():
					text += " Exceptions: %s." % ", ".join(exempt)
				var names: PackedStringArray = battle.passives_for(skill)
				if not names.is_empty():
					text += " Applies: %s." % ", ".join(names)
				if _actor().kit != null and _actor().kit.skill_note(skill) != "":
					text += " " + _actor().kit.skill_note(skill)
				var why: String = battle.why_not(skill)
				if why != "":
					text += " " + why
				_show_message(text)
		Mode.SIGNATURE:
			if _selected < _signature.size():
				var option: KitOption = _signature[_selected]
				if option.preview.is_valid():
					order = option.preview.call()
				elif option.ability != null:
					var targets: Array[Combatant] = battle.get_targets(option.ability)
					order = battle.preview_turn_order(option.ability.get_recovery(), option.ability,
							targets[0] if option.ability.is_single_target() and not targets.is_empty() else null)
				_show_message(option.detail + ("" if option.enabled else " " + option.why))
		Mode.HOLSTER:
			if _selected < _holster.size():
				var option: KitOption = _holster[_selected]
				order = battle.preview_turn_order(TurnTimeline.STANDARD)
				var text: String = "%s: %s" % [option.label, option.detail]
				if option.ability.effect == &"fire":
					var foes: Array[Combatant] = battle.get_holster_targets(&"fire")
					text = battle.firearms.fire_warning(_actor(), foes[0] if not foes.is_empty() else null)
				_show_message(text + ("" if option.enabled else " " + option.why))
		Mode.TEAM:
			if _selected < _team.size():
				order = _team_preview(_team[_selected], null)
		Mode.PICK:
			if _selected < _pick_lines.size():
				_show_message(_pick_lines[_selected])
		Mode.TARGET:
			if _selected < _targets.size():
				var target: Combatant = _targets[_selected]
				if _pending == &"skill":
					order = battle.preview_turn_order(_pending_skill.get_recovery(), _pending_skill, target)
				elif _pending == &"signature" and _pending_signature < _signature.size() \
						and _signature[_pending_signature].ability != null:
					var call: AbilityData = _signature[_pending_signature].ability
					order = battle.preview_turn_order(call.get_recovery(), call, target)
				elif _pending == &"attack":
					order = battle.preview_turn_order(battle.attack_recovery(), null, null)
				elif _pending == &"holster":
					order = battle.preview_turn_order(TurnTimeline.STANDARD, null, null)
				elif _pending == &"team":
					order = _team_preview(_pending_team, target)
				else:
					order = battle.preview_turn_order(TurnTimeline.STANDARD, null, null)
					if _pending == &"item" and target.is_out():
						order = _revive_preview(target)
				_inspect(target)
				_point_at(target)
		Mode.ITEM:
			order = battle.preview_turn_order(TurnTimeline.STANDARD)
	_show_order(order, order != battle.get_turn_order())


func _revive_preview(target: Combatant) -> Array[Combatant]:
	var revive := AbilityData.new()
	revive.target = AbilityData.Target.FALLEN_ALLY
	revive.power_percent = 0
	revive.revive_percent = 1
	return battle.preview_turn_order(TurnTimeline.STANDARD, revive, target)


## The inspection line: health and every status with source and turns left.
func _inspect(target: Combatant) -> void:
	var parts := PackedStringArray()
	parts.append("%s  HP %d/%d" % [target.get_display_name(), target.state.health, target.state.get_max_health()])
	for effect: StatusEffect in target.statuses:
		parts.append(effect.describe())
	if target.guarding:
		parts.append("Guarding")
	if target.exposed:
		parts.append("Exposed")
	if target.staggered:
		parts.append("Staggered")
	if target.covering != null:
		parts.append("Covering %s" % target.covering.get_display_name())
	if target.in_hand == &"handgun":
		var why: String = battle.firearms.why_cannot_fire(target)
		parts.append("Gun ready" + (" (can fire next turn)" if why == "" and not target.is_party() else ""))
	elif target.in_hand == &"taser":
		parts.append("Taser out")
	if target.incapacitated_turns > 0:
		parts.append("Down %d more turn%s" % [target.incapacitated_turns, "" if target.incapacitated_turns == 1 else "s"])
	if target.dread_turns > 0:
		parts.append("Dread: %d turn%s" % [target.dread_turns, "" if target.dread_turns == 1 else "s"])
	if target.tab_target != null:
		parts.append("On the tab vs %s" % target.tab_target.get_display_name())
	if target.wavering:
		parts.append("Wavering (terms could work)")
	if target.rage > 0:
		parts.append("Angry x%d" % target.rage)
	if not target.commitment.is_empty():
		parts.append(battle.describe_intent(target) + " (lands after your next move)")
	if target.revealed:
		var weak: PackedStringArray = []
		for tag: StringName in target.state.data.weaknesses:
			weak.append(String(tag))
		parts.append("Weak to %s" % (", ".join(weak) if not weak.is_empty() else "nothing"))
		var intent: String = battle.describe_intent(target)
		if intent != "":
			parts.append("Next: %s" % intent)
	if target.kit != null:
		parts.append(target.kit.describe().trim_suffix("."))
	_show_message(". ".join(parts) + ".")


func _target_label(target: Combatant) -> String:
	if target.is_out():
		return "%s (down)" % target.get_display_name()
	if _pending == &"guard" and mode != Mode.PICK:
		return "%s (no cover)" % target.get_display_name() if target == _actor() else "Cover %s" % target.get_display_name()
	return "%s  %d/%d%s" % [target.get_display_name(), target.state.health, target.state.get_max_health(),
			"  Dread %d" % target.dread_turns if target.dread_turns > 0 else ""]


# ---- battle events --------------------------------------------------------

func _on_turn_started(actor: Combatant) -> void:
	_refresh()
	if not actor.is_out():
		_rest(actor)
	_show_order(battle.get_turn_order(), false)
	if actor.is_party():
		# The menu opens once the clock has stopped (see _settle_after_clock);
		# an open one (Active mode) stays as it is.
		return
	_hide_menu()
	_run_enemy_turn(actor)


## An enemy's gauge filled: its turn is shown (the clock is frozen), then
## it acts. Afterwards the command menu comes back for the ready member.
func _run_enemy_turn(actor: Combatant) -> void:
	_busy += 1
	await _pause()
	if not is_inside_tree():
		return
	if battle.is_enemy_turn() and battle.get_current_actor() == actor:
		battle.run_enemy_turn()
	_busy -= 1
	_settle()


## A charge started, ended or was interrupted.
func _on_charge_changed(_actor: Combatant) -> void:
	_refresh()
	_show_order(battle.get_turn_order(), false)


## Freezes the clock while an action's message and effects are shown.
func _present_wait() -> void:
	_busy += 1
	await _pause()
	if not is_inside_tree():
		return
	_busy -= 1
	_settle()


func _on_action(action: BattleAction) -> void:
	_hide_menu()
	if _staged != null:
		_behind_call.append(action)
		return
	_log_cut_ins(action)
	if _stage_call(action):
		return
	_show_result(action)
	_present(action)
	_present_wait()


## The message, bars, numbers and poses of [param action], all at once.
func _show_result(action: BattleAction) -> void:
	_show_message(convoy_summary(action) if &"convoy" in action.effects else describe(action))
	_refresh()
	for hit: BattleAction.Hit in action.hits:
		var healing: bool = hit.healed > 0 or hit.stamina > 0 or hit.revived
		if hit.missed:
			_popup(hit.target, "Miss", Color.WHITE)
		elif hit.damage > 0:
			_flash(hit.target, true)
			_popup(hit.target, ("%d!" if hit.critical else "%d") % hit.damage, Color.WHITE)
		elif healing:
			_flash(hit.target, false)
			_popup(hit.target, "+%d" % (hit.healed if hit.healed > 0 else hit.stamina), Color(0.5, 1, 0.5))
		if hit.departed and not (action == _staged and _stage.is_playing()):
			_take_away(hit.target)
	_float_field_notes(action)
	_pose_action(action)


# ---- Alex's calls (docs/BACKUP_PLAYBACK.md) -----------------------------------

## Stages [param action] if it is one of Alex's calls, a charged call's
## phone request or Everybody Eats. The battle has already resolved it; the
## clock is frozen until the reel ends, and what happened shows at its
## impact.
func _stage_call(action: BattleAction) -> bool:
	if turn_delay <= 0.0 and not stage_calls:
		return false
	var reel: CallReel = _call_reel(action)
	if reel == null:
		return false
	_staged = action
	_staged_shown = false
	_busy += 1
	var foes: Array[Node2D] = []
	var allies: Array[Node2D] = []
	_stage.removed = null
	for hit: BattleAction.Hit in action.hits:
		if hit.source(action) != action.actor or not _sprites.has(hit.target):
			continue
		var side: Array[Node2D] = allies if hit.target.is_party() else foes
		if not side.has(_sprites[hit.target]):
			side.append(_sprites[hit.target])
		if hit.departed:
			_stage.removed = _sprites[hit.target]
	_stage.caller = _sprites[action.actor]
	_stage.foes = foes
	_stage.allies = allies
	if action.kind == BattleAction.Kind.CHARGE:
		_show_staged_result()
	elif action.kind == BattleAction.Kind.CALL:
		_show_message("%s calls %s: %s." % [action.actor.get_display_name(), action.title, action.ability.display_name])
	else:
		_show_message("%s: %s!" % [action.actor.get_display_name(), action.title])
	if is_result_pending():
		var numbers: Label = _party_rows[action.actor]["numbers"]
		numbers.text = numbers.text.trim_prefix(READY_MARK)
	_stage.play(reel)
	return true


## True while a staged call has resolved but its impact hasn't been shown:
## the HUD must not give it away.
func is_result_pending() -> bool:
	return _staged != null and not _staged_shown


## Someone left the fight standing: nothing of theirs stays on the field.
func _take_away(who: Combatant) -> void:
	_sprites[who].visible = false
	if _enemy_names.has(who):
		_enemy_names[who].visible = false
		_enemy_bars[who].visible = false


## The running order for [param action], or null if it isn't a call.
func _call_reel(action: BattleAction) -> CallReel:
	var alex: AlexKit = action.actor.kit as AlexKit
	if alex == null:
		return null
	var reel := CallReel.new()
	match action.kind:
		BattleAction.Kind.CHARGE, BattleAction.Kind.CALL:
			var contact: ContactData = alex.contact_of(action.ability)
			if contact == null:
				return null
			var shot: CallShot = CallShot.for_contact(contact.id, contact.ability)
			var quick: bool = _seen_contacts.has(contact.id)
			if not action.charged:
				reel.add_frames(shot, shot.get_request(quick))
			_add_call_lines(reel, action.cut_ins)
			if action.kind == BattleAction.Kind.CALL:
				reel.add_frames(shot, shot.get_arrival(quick))
				_seen_contacts[contact.id] = true
		BattleAction.Kind.ULTIMATE:
			var banners: Array[Dictionary] = action.cut_ins.filter(func(c: Dictionary) -> bool: return c.has("contact"))
			if banners.is_empty():
				return null
			_add_call_lines(reel, action.cut_ins.filter(func(c: Dictionary) -> bool: return not c.has("contact")))
			var quick: bool = _seen_contacts.has(&"everybody_eats")
			for banner: Dictionary in banners:
				var contact: ContactData = banner["contact"]
				var shot: CallShot = CallShot.for_contact(contact.id, contact.ability)
				reel.add_frames(shot, shot.get_arrival(quick), true, banner["text"] as String)
			reel.add_convoy()
			_seen_contacts[&"everybody_eats"] = true
		_:
			return null
	reel.close(turn_delay)
	return reel


func _add_call_lines(reel: CallReel, lines: Array[Dictionary]) -> void:
	for line: Dictionary in lines:
		var text: String = line["text"]
		reel.add_line(line, maxf(turn_delay * 1.3, 0.8), not _seen_lines.has(text))
		_seen_lines[text] = true


func _on_call_step(step: Dictionary) -> void:
	var line: Dictionary = step["line"]
	if not line.is_empty():
		_show_cut_in(line)
	elif _cut_in.visible:
		_hide_cut_in()
	if step["caption"] != "":
		_show_message(step["caption"] as String)
	match step["event"] as StringName:
		CallReel.CONVOY:
			_roll_convoy(0.5)
		CallShot.IMPACT:
			_show_staged_result()


## Puts the staged call's result on screen, once.
func _show_staged_result() -> void:
	if _staged_shown or _staged == null:
		return
	_staged_shown = true
	_show_result(_staged)
	_show_order(battle.get_turn_order(), false)
	if boss_hud != null:
		boss_hud.refresh()
	if _stage.removed != null:
		# In full colour while it is being towed.
		_stage.removed.modulate.a = 1.0


func _on_call_finished() -> void:
	_show_staged_result()
	_hide_cut_in()
	if _convoy_tween != null:
		_convoy_tween.kill()
		_convoy[0].position.x = -140.0
		_convoy[1].position.x = 640.0
	for hit: BattleAction.Hit in _staged.hits:
		if hit.departed:
			_take_away(hit.target)
	if _staged.kind == BattleAction.Kind.CHARGE:
		_rest(_staged.actor)
	while held and is_inside_tree():
		await get_tree().process_frame
	if not is_inside_tree():
		return
	_staged = null
	var behind: Array[BattleAction] = _behind_call
	_behind_call = []
	for action: BattleAction in behind:
		_on_action(action)
	_busy -= 1
	_settle()


## Full status names, in the order they landed: what the party row shows.
func status_line(member: Combatant) -> String:
	var names := PackedStringArray()
	for effect: StatusEffect in member.statuses:
		names.append(effect.data.display_name.trim_prefix("PLACEHOLDER "))
	return ", ".join(names)


## A counter that worked floats a word over whoever it changed (Open, Off
## balance, Ready, Plan off), after the damage numbers, so the player can
## see what their decision did. It names the effect, never the answer.
func _float_field_notes(action: BattleAction) -> void:
	var slot: int = action.field_notes.size()
	for hit: BattleAction.Hit in action.hits:
		if hit.interrupted and _sprites.has(hit.target):
			if turn_delay <= 0.0:
				_popup(hit.target, "Interrupted!", FIELD_NOTE_COLOR, 12.0 * slot)
			else:
				get_tree().create_timer(0.35 + 0.25 * slot).timeout.connect(
						_popup.bind(hit.target, "Interrupted!", FIELD_NOTE_COLOR, 0.0))
			slot += 1
	for i: int in action.field_notes.size():
		var note: Dictionary = action.field_notes[i]
		var on: Combatant = note.get("on") as Combatant
		if on == null or not _sprites.has(on):
			continue
		if turn_delay <= 0.0:
			_popup(on, String(note["text"]), FIELD_NOTE_COLOR, 12.0 * i)
		else:
			get_tree().create_timer(0.35 + 0.25 * i, false).timeout.connect(
					_popup.bind(on, String(note["text"]), FIELD_NOTE_COLOR, 0.0))


## Held battle poses from the party sheets:
## the actor strikes, guards, gives first aid or steps in; whoever is hit
## flinches; the fallen stay down. Others keep their idle frame.
func _pose_action(action: BattleAction) -> void:
	var actor: Combatant = action.actor
	var offensive: bool = action.hits.any(func(h: BattleAction.Hit) -> bool:
			return h.target.is_enemy_of(actor) and h.source(action) == actor)
	var drawn: StringName = &"" if actor.is_party() else EnemyPoses.for_action(action)
	var signed: bool = drawn != &"" and _pose(actor, drawn)
	# A signature replaces the generic pose below; nothing else changes.
	match -1 if signed else int(action.kind):
		BattleAction.Kind.GUARD:
			_pose(actor, &"guard", 0.0)
		BattleAction.Kind.ATTACK, BattleAction.Kind.SPECIAL, BattleAction.Kind.CALL, BattleAction.Kind.ULTIMATE:
			if action.kind == BattleAction.Kind.ULTIMATE and actor.kit is SergioKit:
				_pose(actor, &"watch")
			elif actor.kit is AlexKit and action.kind in [BattleAction.Kind.CALL, BattleAction.Kind.ULTIMATE]:
				_pose(actor, &"call")
			elif actor.kit is AlexKit and action.kind == BattleAction.Kind.SPECIAL:
				_pose(actor, &"command")
			elif action.kind == BattleAction.Kind.ULTIMATE and action.cut_ins.size() > 1 and action.callouts.size() > 0:
				_pose(actor, &"hold_this")
			elif offensive:
				var kick: bool = action.ability != null and action.ability.tags.has(&"kick")
				if not (kick and _pose(actor, &"knee")):
					_pose(actor, &"strike")
			elif action.hits.any(func(h: BattleAction.Hit) -> bool: return h.healed > 0 or h.revived or h.statuses_removed > 0):
				_pose(actor, &"first_aid")
	for kit_owner: Combatant in battle.party:
		if kit_owner.kit is TinaKit and action.cut_ins.any(func(c: Dictionary) -> bool:
				return c.get("title", "") != "" and c["speaker"] == kit_owner.get_display_name()):
			_pose(kit_owner, &"intervene")
	for hit: BattleAction.Hit in action.hits:
		if hit.intercepted_for != null and hit.target.kit is SergioKit:
			_pose(hit.target, &"intercept", 0.45)
		elif hit.damage > 0 and hit.target != actor:
			_pose(hit.target, &"hit", 0.45)


## Holds [param pose] on [param who] if their frames have it, then returns
## to rest after [param seconds] (0: until their next action). Returns
## whether the frames had it.
func _pose(who: Combatant, pose: StringName, seconds: float = 0.6) -> bool:
	var sprite: Node2D = _sprites.get(who)
	if sprite == null or not sprite.call(&"set_pose", pose):
		return false
	# An earlier pose's timer must not cut this one short.
	if _pose_timers.has(who) and _pose_timers[who].is_valid():
		_pose_timers[who].kill()
	if seconds > 0.0 and is_inside_tree():
		var tween: Tween = create_tween()
		_pose_timers[who] = tween
		tween.tween_interval(maxf(seconds, turn_delay * 0.6))
		tween.tween_callback(_rest.bind(who))
	return true


## At rest: down if knocked out, winded below 25% HP, else idle.
func _rest(who: Combatant) -> void:
	var sprite: Node2D = _sprites.get(who)
	if sprite == null:
		return
	if who.is_out() and (sprite.call(&"set_pose", &"down") or sprite.call(&"set_pose", &"defeat")):
		return
	# Drawn back for the blow everyone can see coming.
	if not who.is_party() and battle.is_charging(who) and sprite.call(&"set_pose", &"windup"):
		return
	if who.state.health * 4 < who.state.get_max_health() and sprite.call(&"set_pose", &"winded"):
		return
	# Still on the phone until the crew gets here.
	if who.kit is AlexKit and battle.is_charging(who) and sprite.call(&"set_pose", &"call"):
		return
	if _rest_poses.has(who) and sprite.call(&"set_pose", _rest_poses[who]):
		return
	sprite.call(&"clear_pose")


func _log_cut_ins(action: BattleAction) -> void:
	for line: Dictionary in action.cut_ins:
		var text: String = line["text"]
		if text != "":
			_cut_in_log.append(("%s: %s" % [line["speaker"], text]) if line["speaker"] != "" else text)


## Plays an action's cut-ins, backdrops and temporary effects, and makes
## the next pause wait for them.
func _present(action: BattleAction) -> void:
	if action.cut_ins.is_empty() and action.backdrops.is_empty() and action.effects.is_empty() \
			and action.callouts.is_empty():
		return
	if turn_delay <= 0.0:
		return
	var each: float = maxf(turn_delay * 1.3, 0.8)
	var steps: int = action.cut_ins.size() + action.backdrops.size()
	var quick: float = 0.22
	_extra_wait += each * steps + quick * action.callouts.size() + (0.6 if not action.effects.is_empty() else 0.0)
	var tween: Tween = create_tween()
	var drain: bool = action.effects.has(&"drain_color")
	if drain:
		_drain.visible = true
		tween.tween_property(_drain, ^"modulate:a", 1.0, 0.35)
	if action.effects.has(&"convoy"):
		_roll_convoy(each * maxi(steps, 1))
	var lines: Array[Dictionary] = action.cut_ins.duplicate()
	# Everything Must Go: the handoff, then the routine, then the scuff.
	var last_line: Dictionary = lines.pop_back() if not action.callouts.is_empty() and lines.size() > 0 else {}
	for line: Dictionary in lines:
		tween.tween_callback(_show_cut_in.bind(line))
		tween.tween_interval(each)
	for i: int in action.callouts.size():
		tween.tween_callback(_show_callout.bind(action.callouts[i]))
		tween.tween_interval(quick)
	if not last_line.is_empty():
		tween.tween_callback(_show_cut_in.bind(last_line))
		tween.tween_interval(each)
	for i: int in action.backdrops.size():
		tween.tween_callback(_show_backdrop.bind(action.backdrops[i], i))
		tween.tween_interval(each)
	tween.tween_callback(_hide_cut_in)
	if not action.backdrops.is_empty():
		# Back to the field as it is by then: a bar may have broken.
		tween.tween_callback(func() -> void: _background.texture = _home_backdrop)
	if action.effects.has(&"flash"):
		tween.tween_callback(func() -> void: _flash_rect.modulate.a = 0.7)
		tween.tween_property(_flash_rect, ^"modulate:a", 0.0, 0.35)
	if drain:
		tween.tween_property(_drain, ^"modulate:a", 0.0, 0.5)
		tween.tween_callback(func() -> void: _drain.visible = false)


## A cut-in banner is across the middle of the screen.
func is_banner_up() -> bool:
	return _cut_in.visible


func _show_cut_in(line: Dictionary) -> void:
	var portrait: Texture2D = line["portrait"]
	var speaker: String = line["speaker"]
	_cut_in_face.texture = portrait
	_cut_in_face.visible = portrait != null
	_cut_in_name.text = speaker
	_cut_in_name.visible = speaker != ""
	_cut_in_text.text = line["text"] if line["text"] != "" else "[%s]" % line.get("title", "")
	_cut_in.visible = true
	_cut_in.modulate.a = 0.0
	_cut_in.position.x = -40
	var tween: Tween = create_tween().set_parallel()
	tween.tween_property(_cut_in, ^"modulate:a", 1.0, 0.15)
	tween.tween_property(_cut_in, ^"position:x", 60.0, 0.15)


func _show_callout(move: String) -> void:
	_cut_in.visible = false
	_backdrop_label.text = move.to_upper()
	_backdrop_label.visible = true
	_flash_rect.modulate.a = 0.25
	create_tween().tween_property(_flash_rect, ^"modulate:a", 0.0, 0.18)


func _hide_cut_in() -> void:
	_cut_in.visible = false
	_backdrop_label.visible = false


func _show_backdrop(place: String, _index: int) -> void:
	_cut_in.visible = false
	_background.texture = DISTRICTS.get(place, _background.texture)
	_backdrop_label.text = place.to_upper()
	_backdrop_label.visible = true


## The convoy: something blocks both ends of the street, then clears.
func _roll_convoy(hold: float) -> void:
	var tween: Tween = create_tween().set_parallel()
	_convoy_tween = tween
	tween.tween_property(_convoy[0], ^"position:x", 0.0, 0.4).from(-140.0)
	tween.tween_property(_convoy[1], ^"position:x", 500.0, 0.4).from(640.0)
	tween.chain().tween_interval(hold)
	tween.chain().tween_property(_convoy[0], ^"position:x", -140.0, 0.4)
	tween.parallel().tween_property(_convoy[1], ^"position:x", 640.0, 0.4)


## The reel has already named the contacts. Individual numbers float on their
## targets. Keep the detailed account available through describe().
static func convoy_summary(action: BattleAction) -> String:
	var damage: int = 0
	var healed: int = 0
	var boosted: int = 0
	for hit: BattleAction.Hit in action.hits:
		if hit.target.is_party():
			healed += hit.healed
			if not hit.statuses_added.is_empty():
				boosted += 1
		else:
			damage += hit.damage
	var result := PackedStringArray(["%s  /  %s" % [action.actor.get_display_name(), action.title],
			"%d total damage" % damage, "+%d party HP" % healed])
	if boosted > 0:
		result.append("%d boosted" % boosted)
	if not action.knocked_out.is_empty():
		result.append("%d down" % action.knocked_out.size())
	return "    |    ".join(result)


## One line for the message box.
static func describe(action: BattleAction) -> String:
	var who: String = action.actor.get_display_name()
	var text: String = ""
	match action.kind:
		BattleAction.Kind.ATTACK:
			text = "%s attacks. %s" % [who, _describe_hits(action)]
		BattleAction.Kind.SPECIAL:
			text = "%s uses %s. %s" % [who, action.ability.display_name if action.ability != null else action.title,
					_describe_hits(action)]
		BattleAction.Kind.CALL:
			text = "%s calls %s: %s. %s" % [who, action.title, action.ability.display_name, _describe_hits(action)]
		BattleAction.Kind.ULTIMATE:
			text = "%s: %s! %s" % [who, action.title, _describe_hits(action)]
		BattleAction.Kind.LOST_TURN:
			text = "%s loses the turn." % who
		BattleAction.Kind.FREE, BattleAction.Kind.CHARGE:
			# CHARGE: "X prepares <ability>." comes with the action.
			text = " ".join(action.notes)
			return text
		BattleAction.Kind.ITEM:
			var verb: String = "drinks" if action.item.is_drink else "eats"
			var hit: BattleAction.Hit = action.hits[0]
			if hit.revived:
				text = "%s uses %s. %s is back up with %d HP." % [who, action.item.display_name, hit.target.get_display_name(), hit.target.state.health]
			elif hit.target != action.actor:
				text = "%s gives %s %s. %s." % [who, hit.target.get_display_name(), action.item.display_name,
						ItemData.describe_restored(action.amount, action.stamina_amount)]
			else:
				text = "%s %s %s. %s." % [who, verb, action.item.display_name,
						ItemData.describe_restored(action.amount, action.stamina_amount)]
		BattleAction.Kind.GUARD:
			text = "%s guards." % who
		BattleAction.Kind.ESCAPE:
			text = "%s gets everyone out." % who
		BattleAction.Kind.STUNNED:
			text = "%s is stunned and loses the turn." % who
		BattleAction.Kind.WINDUP:
			text = ""
		BattleAction.Kind.FIREARM:
			if action.firearm == &"fire" or action.ability != null:
				text = "%s %s. %s" % [who, "fires" if action.firearm == &"fire" else "uses " + action.title,
						_describe_hits(action)]
	if action.bonus:
		text = "Bonus action. " + text
	if action.tick_damage > 0:
		text += " %s loses %d HP." % [who, action.tick_damage]
	for down: Combatant in action.knocked_out:
		var cold: bool = action.hits.any(func(h: BattleAction.Hit) -> bool: return h.target == down and h.nonlethal)
		text += " %s is %s." % [down.get_display_name(), "out cold" if cold else "down"]
	for note: String in action.notes:
		text += " " + note
	return text.strip_edges()


static func _describe_hits(action: BattleAction) -> String:
	var parts := PackedStringArray()
	# Status name -> who got it, so a party-wide buff reads as one line.
	var given: Dictionary[String, PackedStringArray] = {}
	var restores: Dictionary[String, PackedStringArray] = {}
	for hit: BattleAction.Hit in action.hits:
		var who_name: String = hit.target.get_display_name()
		var bits := PackedStringArray()
		if hit.counter:
			bits.append("%s counters." % hit.by.get_display_name())
		if hit.intercepted_for != null:
			bits.append("%s steps in front of %s%s." % [who_name, hit.intercepted_for.get_display_name(),
					" (the watch)" if hit.by_watch else ""])
		if hit.auto_dodged:
			bits.append("%s slips it." % who_name)
		elif hit.missed:
			bits.append("%s dodges." % who_name)
		elif hit.departed:
			bits.append("%s leaves the fight." % who_name)
		elif hit.damage > 0:
			bits.append("%s takes %d damage%s%s." % [who_name, hit.damage, " (critical)" if hit.critical else "",
					" (weak spot)" if hit.weakness else ""])
		if hit.executed:
			bits.append("Finished.")
		if hit.survived:
			bits.append("%s holds on at 1 HP%s." % [who_name, " (%s)" % hit.saved_note if hit.saved_note != "" else ""])
		if hit.stolen != null:
			bits.append("Lifted a %s." % hit.stolen.display_name)
		if hit.buff_taken != null:
			bits.append("Took %s." % hit.buff_taken.display_name)
		if hit.revived:
			bits.append("%s is back up." % who_name)
		elif hit.healed > 0:
			restores.get_or_add("%d HP" % hit.healed, PackedStringArray()).append(who_name)
		if hit.stamina > 0:
			restores.get_or_add("%d SP" % hit.stamina, PackedStringArray()).append(who_name)
		if hit.interrupted:
			bits.append("%s is interrupted." % who_name)
		if hit.guard_broken:
			bits.append("Guard broken.")
		if hit.staggered:
			bits.append("%s staggers." % who_name)
		for status: StatusData in hit.statuses_added:
			if not given.has(status.display_name):
				given[status.display_name] = PackedStringArray()
			given[status.display_name].append(who_name)
		if hit.statuses_removed > 0:
			bits.append("%d effect%s removed." % [hit.statuses_removed, "" if hit.statuses_removed == 1 else "s"])
		if hit.work_shift < 0.0:
			bits.append("%s moves up." % who_name)
		elif hit.work_shift > 0.0 and not hit.staggered:
			bits.append("%s is pushed back." % who_name)
		if hit.intercepted_for == null and bits.is_empty() and action.ability != null and action.ability.intercept:
			bits.append("%s is covering %s." % [action.actor.get_display_name(), who_name])
		if not bits.is_empty():
			parts.append(" ".join(bits))
	for amount: String in restores:
		var names: PackedStringArray = restores[amount]
		if names.size() == 1:
			parts.append("%s recovers %s." % [names[0], amount])
		else:
			parts.append("Each recovers %s (%s)." % [amount, ", ".join(names)])
	for status: String in given:
		parts.append("%s: %s." % [", ".join(given[status]), status])
	return " ".join(parts)


func _on_ended(outcome: Battle.Outcome) -> void:
	_hide_menu()
	# A call that ends the fight plays out first.
	while _staged != null:
		await get_tree().process_frame
		if not is_inside_tree():
			return
	_show_order([] as Array[Combatant], false)
	await _pause()
	if not is_inside_tree():
		return
	for enemy: Combatant in battle.enemies:
		if enemy.is_out():
			_sprites[enemy].visible = false
	match outcome:
		Battle.Outcome.VICTORY:
			_show_message("Victory!" + ("  " + "  ".join(battle.victory_notes) if not battle.victory_notes.is_empty() else ""))
		Battle.Outcome.ESCAPED:
			_show_message("Got away.")
		_:
			_show_message("Defeated...")
	if _from_map:
		_settle_fight(outcome)
		if outcome == Battle.Outcome.VICTORY and results_screen != null:
			_play_victory_cue()
	mode = Mode.ENDED
	_guard.arm(&"interact")


func _pause() -> void:
	var wait: float = turn_delay + _extra_wait
	_extra_wait = 0.0
	if wait > 0.0:
		await get_tree().create_timer(wait, false).timeout
	else:
		await get_tree().process_frame
	while held and is_inside_tree():
		await get_tree().process_frame


func _show_message(text: String) -> void:
	_message.text = text
	_message.visible = not text.is_empty()
	_message.size.y = 0.0
	if boss_hud != null:
		_fit_message_above_boss()


## Under a boss overlay the log only has the strip down to [constant
## BossHud.TOP]. A long one closes up its lines, then drops a size; nothing
## is cut.
func _fit_message_above_boss() -> void:
	# [top, font size, line spacing], roomiest first.
	for style: Array in [[51.0, 10, 3], [49.0, 10, -3], [49.0, 8, -2]]:
		_message.position.y = style[0]
		_message.add_theme_font_size_override(&"font_size", style[1] as int)
		_message.add_theme_constant_override(&"line_spacing", style[2] as int)
		_message.size.y = 0.0
		if _message.position.y + _message.get_minimum_size().y <= BossHud.TOP:
			break


func _refresh() -> void:
	if is_result_pending():
		return
	for member: Combatant in battle.party:
		var row: Dictionary = _party_rows[member]
		var s: CharacterState = member.state
		(row["hp"] as ProgressBar).max_value = s.get_max_health()
		(row["hp"] as ProgressBar).value = s.health
		(row["sp"] as ProgressBar).max_value = s.get_max_stamina()
		(row["sp"] as ProgressBar).value = s.stamina
		var tags := PackedStringArray()
		var charging: AbilityData = battle.get_queued_ability(member)
		var status_text: String = status_line(member)
		if battle.is_charging(member):
			var winding: String = "Charging: %s" % (charging.display_name if charging != null else "...")
			status_text = winding if status_text == "" else "%s | %s" % [winding, status_text]
		(row["statuses"] as Label).text = status_text
		if member.guarding:
			tags.append("Grd")
		if member.tab_target != null:
			tags.append("Tab")
		if member.in_hand == &"handgun":
			tags.append("GUN %d" % member.get_rounds())
		elif member.in_hand == &"taser":
			tags.append("TSR %d" % member.state.taser_cartridges)
		if member.kit != null:
			tags.insert(0, member.kit.meter_text())
		var protector: Combatant = battle.get_watch_protector(member)
		var watch: TextureRect = row["watch"]
		watch.visible = protector != null
		watch.texture = protector.state.data.portrait if protector != null else null
		if protector != null:
			tags.append("<%s" % protector.get_display_name())
		if battle.timeline.is_recovering(member):
			tags.append("Rec")
		var ready_mark: String = READY_MARK if battle.ready_party.has(member) else ""
		(row["numbers"] as Label).text = "%sHP %d/%d  SP %d/%d  %s" % [ready_mark, s.health, s.get_max_health(),
				s.stamina, s.get_max_stamina(), " ".join(tags)]
		var sprite: Node2D = _sprites[member]
		var down: bool = member.is_out() and sprite.call(&"get_pose") == &"down"
		sprite.modulate.a = 1.0 if down or not member.is_out() else 0.35
		if member.is_out() and not down:
			_rest(member)
			sprite.modulate.a = 1.0 if sprite.call(&"get_pose") == &"down" else 0.35
		elif not member.is_out() and sprite.call(&"get_pose") == &"down":
			_rest(member)
	for enemy: Combatant in battle.enemies:
		# A boss's next bar can be longer or shorter than the last.
		_enemy_bars[enemy].max_value = enemy.state.get_max_health()
		_enemy_bars[enemy].value = enemy.state.health
		if _enemy_names.has(enemy):
			var label: Label = _enemy_names[enemy]
			var base: String = _enemy_label(enemy)
			label.text = base + ("  GUN" if enemy.in_hand == &"handgun" else "") \
					+ ("  !" if not enemy.commitment.is_empty() else "") + ("  ?" if enemy.wavering else "") \
					+ ("  OPEN" if enemy.exposed and not enemy.is_out() else "")
			label.add_theme_color_override(&"font_color",
					WINDUP_COLOR if battle.is_charging(enemy) and not enemy.is_out() else ENEMY_COLOR)
			if label.has_meta(&"below"):
				_place_name_below(label)
			# Beside the sprite, not across it: a long name grows leftwards.
			elif battle.enemies.size() > 1:
				var column: float = label.get_meta(&"column")
				var width: float = label.get_combined_minimum_size().x
				label.position.x = minf(column - 58.0, column - 12.0 - width)
		var shown_down: bool = _show_enemy_state(enemy)
		_sprites[enemy].modulate.a = 0.35 if enemy.is_out() and not shown_down else 1.0
	if _escalation_label != null and battle.firearms != null:
		var line: String = battle.firearms.describe()
		var names := PackedStringArray()
		for e: Combatant in battle.firearms.ready_shooters():
			if battle.firearms.why_cannot_fire(e) == "":
				names.append(e.get_display_name())
		if not names.is_empty():
			line += "  ·  Can fire: %s" % ", ".join(names)
		_escalation_label.text = line
		_escalation_label.add_theme_color_override(&"font_color", [Color(0.7, 0.75, 0.8), Color(1, 0.8, 0.3),
				Color(1, 0.35, 0.3)][battle.firearms.state])
	_refresh_mind()


## An enemy with drawn poses goes down where they stood, and draws back while
## a big one is on its way. Returns whether they are shown down.
func _show_enemy_state(enemy: Combatant) -> bool:
	var sprite: Node2D = _sprites[enemy]
	var pose: StringName = sprite.call(&"get_pose")
	var winding_up: bool = battle.is_charging(enemy) and not enemy.is_out()
	if (pose == &"" and (enemy.is_out() or winding_up)) or (pose == &"windup" and not winding_up):
		_rest(enemy)
		pose = sprite.call(&"get_pose")
	# The last blow shows first, then they drop.
	return pose in [&"defeat", &"down"] or (pose == &"hit" and _has_defeat(enemy))


func _has_defeat(enemy: Combatant) -> bool:
	var frames: SpriteFrames = enemy.state.data.battle_frames
	return frames != null and (frames.has_animation(&"pose_defeat") or frames.has_animation(&"pose_down"))


## Two drawn enemies side by side: names under their feet, growing away from
## each other, so neither a name nor its marks cross a body.
func _place_name_below(label: Label) -> void:
	var column: float = label.get_meta(&"column")
	if label.get_meta(&"below") == 0:
		label.position.x = column - 28.0
	else:
		label.position.x = column + 28.0 - label.get_combined_minimum_size().x


## Redraws the strip: party portraits, enemy initials, the one acting now
## framed white; a preview frames changed slots gold.
func _show_order(order: Array[Combatant], previewing: bool) -> void:
	if is_result_pending():
		return
	_shown_order = order
	var base: Array[Combatant] = battle.get_turn_order() if previewing else order
	for i: int in _queue_panels.size():
		var panel: PanelContainer = _queue_panels[i]
		panel.visible = i < order.size()
		if not panel.visible:
			continue
		var who: Combatant = order[i]
		var face: TextureRect = panel.get_node(^"Face") as TextureRect
		var initial: Label = panel.get_node(^"Initial") as Label
		var portrait: Texture2D = BossArt.face_for(who.state.data)
		face.texture = portrait
		face.visible = portrait != null
		initial.visible = portrait == null
		initial.text = _initials(who)
		initial.add_theme_color_override(&"font_color", PARTY_COLOR if who.is_party() else ENEMY_COLOR)
		var style: StyleBoxFlat = panel.get_theme_stylebox(&"panel") as StyleBoxFlat
		var changed: bool = previewing and (i >= base.size() or base[i] != who)
		style.border_color = PREVIEW_BORDER if changed else (Color.WHITE if i == 0 else Color(0.45, 0.45, 0.55))
		style.bg_color = Color(0.25, 0.12, 0.12, 0.95) if not who.is_party() else Color(0.09, 0.11, 0.32, 0.95)


## Per-frame HUD for the ATB clock: gauges, READY and charge styles, who is
## picked. Display only.
func _update_atb_hud() -> void:
	var pulse: float = 0.75 + 0.25 * sin(_blink * 6.0)
	for member: Combatant in battle.party:
		var row: Dictionary = _party_rows[member]
		var gauge: ProgressBar = row["atb"]
		var fill: StyleBoxFlat = gauge.get_theme_stylebox(&"fill") as StyleBoxFlat
		var ready: bool = battle.ready_party.has(member)
		var color: Color = ATB_COLOR
		var name_color: Color = PARTY_COLOR
		if member.is_out():
			color = RECOVER_COLOR
			name_color = DIM
		elif battle.is_charging(member):
			color = CHARGE_COLOR
			name_color = CHARGE_COLOR
		elif ready:
			color = READY_COLOR
			color.a = pulse
		elif battle.timeline.is_recovering(member):
			color = RECOVER_COLOR
			name_color = DIM
		gauge.value = 0.0 if member.is_out() else battle.get_gauge(member)
		fill.bg_color = color
		var picked: bool = ready and member == _actor()
		var name_label: Label = row["name"]
		name_label.add_theme_color_override(&"font_color", Color.WHITE if picked else name_color)
		var shown: String = (CURSOR if picked else "") + member.get_display_name()
		if name_label.text != shown:
			name_label.text = shown
		var numbers: Label = row["numbers"]
		numbers.modulate.a = pulse if ready else 1.0


## "WAIT" while a Wait-mode menu holds the clock; "ACTIVE" in Active mode.
func _update_clock_label() -> void:
	if _clock_label == null:
		return
	if settings.mode == CombatSettings.Mode.ACTIVE:
		_clock_label.text = "ACTIVE"
	elif mode in MENU_MODES:
		_clock_label.text = "WAIT"
	else:
		_clock_label.text = ""


func _initials(who: Combatant) -> String:
	var short: String = who.state.data.display_name.trim_prefix("PLACEHOLDER ").strip_edges()
	if not who.letter.is_empty():
		return short.left(2).capitalize() + who.letter
	# "Rowdy club crowd 1" to "4" have no letter: keep the number, or all four read alike.
	var last: String = short.get_slice(" ", short.get_slice_count(" ") - 1)
	if last.is_valid_int():
		return short.left(3).capitalize() + " " + last
	return short.left(3).capitalize()


## The name over an enemy: in full (lettered among namesakes) while it fits
## between the two columns, initials otherwise.
func _enemy_label(enemy: Combatant) -> String:
	if battle.enemies.size() == 1:
		return enemy.get_display_name()
	var full: String = enemy.get_display_name().trim_prefix("PLACEHOLDER ").strip_edges()
	var width: float = ThemeDB.fallback_font.get_string_size(full, HORIZONTAL_ALIGNMENT_LEFT, -1, SMALL_FONT).x
	return full if width <= ENEMY_NAME_WIDTH else _initials(enemy)


func _point_at(target: Combatant) -> void:
	_cursor.visible = true
	_cursor.position = _sprites[target].position + Vector2(0, -_sprite_height(target) - 6)


func _sprite_height(c: Combatant) -> int:
	return BossArt.height_for(c.state.data)


func _flash(target: Combatant, hurt: bool) -> void:
	var sprite: Node2D = _sprites[target]
	var base: Color = sprite.modulate
	var tween: Tween = create_tween()
	tween.tween_property(sprite, ^"modulate", Color(1, 0.3, 0.3, base.a) if hurt else Color(0.5, 1, 0.5, base.a), 0.08)
	tween.tween_property(sprite, ^"modulate", base, 0.2)


## The lowest screen row the text above the battlefield reaches at
## [param x]: the log, and on the left the boss overlay.
func popup_ceiling(x: float) -> float:
	var ceiling: float = 0.0
	if not _message.text.is_empty():
		ceiling = _message.position.y + _message.get_line_count() * _message.get_line_height()
	if boss_hud != null and boss_hud.covers(x):
		ceiling = maxf(ceiling, boss_hud.bottom_edge())
	return ceiling


func _popup(target: Combatant, text: String, color: Color, raise: float = 0.0) -> void:
	if not is_inside_tree() or not _sprites.has(target):
		return
	var label := _label(color)
	label.text = text
	var at: Vector2 = _sprites[target].position + Vector2(-8, -_sprite_height(target) - 16 - raise)
	# Popups rise 16 px: start low enough that they never end up on the log
	# or the boss overlay. A second note then stacks downward instead.
	var ceiling: float = popup_ceiling(at.x)
	if at.y - POPUP_RISE < ceiling:
		at.y = ceiling + POPUP_RISE + raise
	label.position = at
	add_child(label)
	var tween: Tween = create_tween()
	tween.tween_property(label, ^"position:y", label.position.y - POPUP_RISE, 0.6)
	tween.parallel().tween_property(label, ^"modulate:a", 0.0, 0.6).set_delay(0.3)
	tween.tween_callback(label.queue_free)


# ---- layout (placeholder) -------------------------------------------------

## Where the party member in [param slot] stands.
func party_spot(slot: int) -> Vector2:
	var at: Vector2 = PARTY_SPOTS[slot]
	if GameState.encounter != null:
		at.y += GameState.encounter.party_drop
	return Vector2(640.0 - at.x, at.y) if mirrored_field else at


func _build() -> void:
	_background = TextureRect.new()
	_background.texture = DISTRICTS["Whitestone"]
	if backdrop != null:
		_background.texture = backdrop
	elif GameState.encounter != null and GameState.encounter.backdrop != null:
		_background.texture = GameState.encounter.backdrop
	_home_backdrop = _background.texture
	_background.size = Vector2(640, 260)
	_background.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_background)
	var shade := ColorRect.new()
	shade.size = Vector2(640, 260)
	shade.color = Color(0.035, 0.035, 0.08, 0.23)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	var ribbon := ColorRect.new()
	ribbon.size = Vector2(640, 82)
	ribbon.color = Color(0.025, 0.025, 0.06, 0.56)
	ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ribbon)

	var count: int = battle.enemies.size()
	var rows: int = ceili(count / 2.0)
	mirrored_field = battle.enemies.any(func(c: Combatant) -> bool:
			return BossArt.faces_left(BossArt.frames_for(c.state.data)))
	for i: int in count:
		var enemy: Combatant = battle.enemies[i]
		# Two columns, front (right) column first, rows centred on the ground.
		var at := Vector2(210 - 90 * (i % 2), 196 + 46 * (i / 2) - 23 * (rows - 1))
		if mirrored_field:
			at.x = 640.0 - at.x
			# Lower as well where the boss overlay is, to clear it.
			if battle.enemies.any(func(c: Combatant) -> bool: return c.state.data.kit is BossKitData):
				at.y += 18.0
		# The red tint marks placeholder enemies only; real art keeps its colours.
		var frames: SpriteFrames = BossArt.frames_for(enemy.state.data)
		var enemy_tint: Color = Color.WHITE if frames != null else ENEMY_TINT
		# On a swapped field those without left-facing art turn round: the
		# placeholder walks the other way, a drawn east-facing sheet mirrors.
		var turn: bool = mirrored_field and not BossArt.faces_left(frames)
		_sprites[enemy] = _sprite(at, Direction8.WEST if turn and frames == null else Direction8.EAST,
				enemy_tint, frames, BossArt.height_for(enemy.state.data))
		if turn and frames != null:
			_sprites[enemy].scale.x = -1.0
		var name_label := _label(ENEMY_COLOR)
		name_label.add_theme_font_size_override(&"font_size", SMALL_FONT)
		name_label.add_theme_color_override(&"font_outline_color", NAME_OUTLINE)
		name_label.add_theme_constant_override(&"outline_size", 4)
		name_label.text = _enemy_label(enemy)
		name_label.position = at + Vector2(-58 if count > 1 else -40, -34 if count > 1 else 4)
		add_child(name_label)
		name_label.set_meta(&"column", at.x)
		_enemy_names[enemy] = name_label
		var bar := _bar(HEALTH_COLOR, Vector2(30, 3))
		bar.max_value = enemy.state.get_max_health()
		bar.position = at + Vector2(-58, -20) if count > 1 else at + Vector2(-20, 20)
		add_child(bar)
		_enemy_bars[enemy] = bar
		if count == 2 and enemy.state.data.battle_frames != null:
			name_label.set_meta(&"below", i)
			name_label.position.y = at.y + 1.0
			_place_name_below(name_label)
			bar.position = at + Vector2(-15, 15)
	for member: Combatant in battle.party:
		var tint: Color = Color.WHITE if member.state.data.battle_frames != null else Color(0.7, 0.9, 1)
		var sheet: SpriteFrames = member.state.data.battle_frames
		if mirrored_field and MIRRORED_SHEETS.has(member.state.data.id):
			sheet = MIRRORED_SHEETS[member.state.data.id]
		_sprites[member] = _sprite(party_spot(member.slot), Direction8.WEST, tint,
				sheet, member.state.data.battle_sprite_height)
		# The party's sheets face left; on the left they turn to face right.
		if mirrored_field:
			_sprites[member].scale.x = -1.0
	# Names and health bars over every fighter, so the one in front never
	# covers the name of the one beside them.
	for enemy: Combatant in battle.enemies:
		move_child(_enemy_bars[enemy], -1)
		move_child(_enemy_names[enemy], -1)
	_stage = CallStage.new()
	_stage.name = "CallStage"
	_stage.mirrored = mirrored_field
	_stage.step_shown.connect(_on_call_step)
	_stage.finished.connect(_on_call_finished)
	add_child(_stage)

	var strip_width: float = TurnTimeline.FORECAST_LENGTH * (QUEUE_SLOT.x + QUEUE_GAP) - QUEUE_GAP
	for i: int in TurnTimeline.FORECAST_LENGTH:
		var panel := _panel(Vector2((640 - strip_width) / 2.0 + i * (QUEUE_SLOT.x + QUEUE_GAP), 4), QUEUE_SLOT)
		var style: StyleBoxFlat = panel.get_theme_stylebox(&"panel") as StyleBoxFlat
		style.set_border_width_all(2 if i == 0 else 1)
		style.set_content_margin_all(4)
		panel.custom_minimum_size = QUEUE_SLOT
		panel.visible = false
		add_child(panel)
		var face := TextureRect.new()
		face.name = "Face"
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		face.custom_minimum_size = PORTRAIT_SIZE
		face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		panel.add_child(face)
		var initial := _label(Color.WHITE)
		initial.name = "Initial"
		initial.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		initial.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		panel.add_child(initial)
		_queue_panels.append(panel)

	var order_label := _label(Color(1, 0.87, 0.52))
	order_label.position = Vector2(12, 16)
	order_label.text = "TURN ORDER"
	order_label.add_theme_font_size_override(&"font_size", 10)
	add_child(order_label)
	_message = _label(Color(0.94, 0.96, 1))
	var paper := StyleBoxFlat.new()
	paper.bg_color = Color(0.045, 0.055, 0.15, 0.91)
	paper.border_width_left = 3
	paper.border_color = Color(1.0, 0.79, 0.42)
	paper.content_margin_left = 7
	paper.content_margin_right = 6
	_message.add_theme_stylebox_override(&"normal", paper)
	_message.visible = false
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message.position = Vector2(6, 51)
	_message.size = Vector2(628, 0)
	_message.add_theme_font_size_override(&"font_size", 10)
	add_child(_message)

	_cursor = Polygon2D.new()
	_cursor.polygon = PackedVector2Array([Vector2(-5, -6), Vector2(5, -6), Vector2(0, 0)])
	_cursor.color = PREVIEW_BORDER
	_cursor.visible = false
	add_child(_cursor)

	# 100 tall (was 90 from 264): each party row now has a second line for
	# full status names.
	var bottom := _panel(Vector2(8, 255), Vector2(624, 100))
	add_child(bottom)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override(&"separation", 12)
	bottom.add_child(columns)
	var left := VBoxContainer.new()
	left.add_theme_constant_override(&"separation", 0)
	left.custom_minimum_size = Vector2(370, 0)
	columns.add_child(left)
	for member: Combatant in battle.party:
		var line := HBoxContainer.new()
		line.add_theme_constant_override(&"separation", 6)
		left.add_child(line)
		var name_label := _label(PARTY_COLOR)
		name_label.text = member.get_display_name()
		name_label.custom_minimum_size = Vector2(60, 0)
		name_label.clip_text = true
		line.add_child(name_label)
		var bars := VBoxContainer.new()
		bars.add_theme_constant_override(&"separation", 1)
		bars.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(bars)
		var hp := _bar(HEALTH_COLOR, Vector2(52, 4))
		bars.add_child(hp)
		var sp := _bar(STAMINA_COLOR, Vector2(52, 3))
		bars.add_child(sp)
		# The ATB gauge: thin, fills to a gold READY (ADR 0037).
		var atb := _bar(ATB_COLOR, Vector2(52, 3))
		atb.max_value = 1.0
		atb.step = 0.0
		bars.add_child(atb)
		# Ettore's Watch: the wearer's face beside the ally they'll cover.
		var watch := TextureRect.new()
		watch.custom_minimum_size = Vector2(12, 12)
		watch.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		watch.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		watch.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		watch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		watch.visible = false
		line.add_child(watch)
		var right := VBoxContainer.new()
		right.add_theme_constant_override(&"separation", -4)
		right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(right)
		var numbers := _label(Color.WHITE)
		numbers.add_theme_font_size_override(&"font_size", 10)
		right.add_child(numbers)
		# Statuses by their full names on their own line (balance pass,
		# 2026-12-20: four-letter cuts were unreadable). Only an overlong
		# list is cut, with an ellipsis.
		var statuses := _label(STATUS_COLOR)
		statuses.add_theme_font_size_override(&"font_size", 8)
		statuses.clip_text = true
		statuses.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		statuses.custom_minimum_size = Vector2(STATUS_WIDTH, 0)
		right.add_child(statuses)
		_party_rows[member] = {"name": name_label, "hp": hp, "sp": sp, "numbers": numbers, "watch": watch,
				"statuses": statuses, "atb": atb}

	_clock_label = _label(Color(0.85, 0.9, 1.0))
	_clock_label.add_theme_font_size_override(&"font_size", SMALL_FONT)
	_clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_clock_label.position = Vector2(560, 4)
	_clock_label.size = Vector2(76, 12)
	add_child(_clock_label)

	_menu_box = VBoxContainer.new()
	_menu_box.add_theme_constant_override(&"separation", 0)
	_menu_box.visible = false
	columns.add_child(_menu_box)
	var heading := HBoxContainer.new()
	heading.add_theme_constant_override(&"separation", 8)
	_menu_box.add_child(heading)
	_menu_title = _label(PARTY_COLOR)
	_menu_title.add_theme_font_size_override(&"font_size", 10)
	heading.add_child(_menu_title)
	_menu_more = _label(Color(0.8, 0.8, 0.85))
	_menu_more.add_theme_font_size_override(&"font_size", 10)
	heading.add_child(_menu_more)
	_menu = VBoxContainer.new()
	_menu.add_theme_constant_override(&"separation", -2)
	_menu_box.add_child(_menu)
	_build_effects()
	_refresh()
	_update_atb_hud()
	_update_clock_label()


## Temporary presentation pieces, hidden until an action uses them.
func _build_effects() -> void:
	_escalation_label = _label(Color(0.7, 0.75, 0.8))
	_escalation_label.add_theme_font_size_override(&"font_size", SMALL_FONT)
	_escalation_label.position = Vector2(8, 237)
	add_child(_escalation_label)
	_mind_panel = PanelContainer.new()
	var shade := StyleBoxFlat.new()
	shade.bg_color = Color(0, 0, 0, 0.82)
	shade.set_content_margin_all(4)
	_mind_panel.add_theme_stylebox_override(&"panel", shade)
	_mind_panel.position = Vector2(4, 84)
	_mind_panel.size = Vector2(632, 0)
	_mind_panel.z_index = 50
	_mind_panel.visible = false
	_mind_label = _label(Color(0.75, 1, 0.8))
	_mind_label.add_theme_font_size_override(&"font_size", 7)
	_mind_label.custom_minimum_size = Vector2(624, 0)
	_mind_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_mind_panel.add_child(_mind_label)
	add_child(_mind_panel)
	_backdrop_label = _label(Color(1, 1, 1, 0.85))
	_backdrop_label.add_theme_font_size_override(&"font_size", 28)
	_backdrop_label.position = Vector2(0, 96)
	_backdrop_label.size = Vector2(640, 40)
	_backdrop_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_backdrop_label.visible = false
	_backdrop_label.z_index = 10
	add_child(_backdrop_label)
	for i: int in 2:
		var truck := TextureRect.new()
		truck.texture = preload("res://assets/pt08/convoy.png")
		truck.flip_h = i == 1
		truck.mouse_filter = Control.MOUSE_FILTER_IGNORE
		truck.size = Vector2(140, 70)
		truck.position = Vector2(-140.0 if i == 0 else 640.0, 150)
		add_child(truck)
		# Behind everyone, so the result stays readable.
		move_child(truck, _sprites[battle.enemies[0]].get_index())
		_convoy.append(truck)
	_flash_rect = ColorRect.new()
	_flash_rect.color = Color.WHITE
	_flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash_rect.modulate.a = 0.0
	add_child(_flash_rect)
	_drain = ColorRect.new()
	_drain.set_anchors_preset(Control.PRESET_FULL_RECT)
	_drain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var material := ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = DRAIN_SHADER
	material.shader = shader
	_drain.material = material
	_drain.modulate.a = 0.0
	_drain.visible = false
	add_child(_drain)
	_cut_in = _panel(Vector2(60, 90), Vector2(520, 108))
	_cut_in.z_index = 10
	_cut_in.visible = false
	add_child(_cut_in)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 10)
	_cut_in.add_child(row)
	_cut_in_face = TextureRect.new()
	_cut_in_face.custom_minimum_size = Vector2(96, 96)
	_cut_in_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cut_in_face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_cut_in_face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	row.add_child(_cut_in_face)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(words)
	_cut_in_name = _label(PARTY_COLOR)
	words.add_child(_cut_in_name)
	_cut_in_text = _label(Color.WHITE)
	_cut_in_text.add_theme_font_size_override(&"font_size", 16)
	_cut_in_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_cut_in_text.custom_minimum_size = Vector2(380, 0)
	words.add_child(_cut_in_text)


func _sprite(at: Vector2, facing: int, tint: Color, frames: SpriteFrames = null, height: int = 48) -> Node2D:
	var sprite := AnimatedSprite2D.new()
	sprite.sprite_frames = frames if frames != null else FRAMES
	sprite.set_script(SPRITE_SCRIPT)
	sprite.set(&"map_scaled", false)
	sprite.position = at
	var h: int = height if frames != null else 48
	sprite.offset = Vector2(0, -h / 2.0)
	sprite.modulate = tint
	add_child(sprite)
	sprite.call(&"show_state", facing, false)
	return sprite


func _panel(at: Vector2, panel_size: Vector2) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.position = at
	panel.size = panel_size
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.09, 0.11, 0.32, 0.95)
	style.set_border_width_all(2)
	style.border_color = Color(0.92, 0.92, 0.96)
	style.set_corner_radius_all(3)
	style.set_content_margin_all(6)
	panel.add_theme_stylebox_override(&"panel", style)
	return panel


func _bar(color: Color, bar_size: Vector2) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = bar_size
	bar.size = bar_size
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.05, 0.05, 0.08)
	bar.add_theme_stylebox_override(&"fill", fill)
	bar.add_theme_stylebox_override(&"background", back)
	return bar


func _label(color: Color) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override(&"font_size", FONT_SIZE)
	label.add_theme_color_override(&"font_color", color)
	return label
