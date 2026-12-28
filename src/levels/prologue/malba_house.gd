extends PrologueScene
## The DiStefano kitchen in Malba: one scene, one fixed camera, four beats.
##
## [code]evening[/code] (1990, 4 / The kitchen phone): Ettore comes in with
## groceries and hooks his keys. Dial home. Alex calls
## from upstairs.
## [code]morning[/code] (1990, 6 / The ride): a dial tone if you pick up the
## phone. Ettore comes down; he takes his keys and asks how to do this.
## [code]bag[/code] (1990): in through the back door with the bag, up to
## Alex's room.
## [code]2002[/code] (7 / Twelve years later): hang up your keys, pass Alex
## at the mirror, carry the good plates, then dry with Ettore or follow Alex.
## The prologue ends on the chapter card; the back door then leads, by car
## ([TravelHome]), to 150th Street (GameState.FIRST_LEVEL).
##
## The hook, the wall phone, the mirror and the sink never move between years.

const RIDE: String = "res://data/dialogue/prologue_6_the_ride.txt"
const LATER: String = "res://data/dialogue/prologue_7_twelve_years.txt"
## Only the return with the bag shares the bedroom cue.
const EVENING_CUE: StringName = &"groceries"
const REPRISE_CUE: StringName = &"malba_sunday"
const BAG_CUE: StringName = &"under_my_roof"
const HOUSE_CUE_FADE: float = 2.5
## On the first evening it is there as he walks in, held under the keys, the
## groceries and the phone, and gone before the stereo.
const EVENING_FADE: float = 0.4
const EVENING_DB: float = -4.0
const BEFORE_THE_STEREO: float = 0.5
const ADULT_ALEX: String = "res://assets/characters/alex/alex_frames.tres"
## The painted mirror's glass; the nearest Sergio can stand to it (the counter
## run's floor line and his feet); and where his feet show in the glass there.
const MIRROR_GLASS := Rect2(502, 84, 41, 77)
const MIRROR_NEAR_FEET: float = 189.0
const MIRROR_NEAR_IMAGE: float = 160.0
## The people-size mirror is shorter than he is, so he's smaller in it.
const MIRROR_NEAR_SCALE: float = 0.86
const MIRROR_CLIMB: float = 0.16
## Where Ettore stands to wash up, where Sergio dries beside him (under the
## stack on the counter), and the glass cupboard Ettore looks to.
const AT_THE_SINK: Vector2 = Vector2(326, 182)
const DRYING: Vector2 = Vector2(383, 190)
const CUPBOARD: Vector2 = Vector2(436, 86)
## Where Alex stands in 2002: at the mirror, then at the edge of the next room
## with the phone, in plain sight.
const AT_THE_PHONE: Vector2 = Vector2(612, 250)
const FOLLOWS_TO: Vector2 = Vector2(574, 252)
## The bag against his chest, facing east.
const IN_HIS_ARMS: Vector2 = Vector2(20, -44)
## At the counter with the groceries.
const AT_THE_COUNTER: Vector2 = Vector2(196, 186)
const GROCERIES: String = "res://assets/environment/pt06/malba_house/groceries.png"

@onready var _ettore: Npc = %Ettore
@onready var _alex: Npc = %Alex
@onready var _hook: StoryProp = %KeyHook
@onready var _keys: StoryProp = %Keys
@onready var _worn_paint: Polygon2D = %WornPaint
@onready var _window_dim: ColorRect = %WindowDim
@onready var _plates: StoryProp = %Plates
@onready var _phone: StoryProp = %WallPhone
@onready var _groceries: StoryProp = %Groceries
@onready var _cabinet: StoryProp = %Cabinet
@onready var _by_sink: StoryProp = %BySink
@onready var _towel: StoryProp = %Towel
@onready var _stairs_zone: StoryZone = %StairsZone
@onready var _mirror_zone: StoryZone = %MirrorZone
@onready var _follow_spot: StoryProp = %FollowAlex
@onready var _back_door_zone: StoryZone = %BackDoorZone

var _dial_tone: AudioStreamPlayer
var _phone_guard := PressGuard.new()
var _ettore_waiting: bool = false


func _ready() -> void:
	teen_cast = get_stage() != &"2002"
	super()
	_hang_mirror()


func _hang_mirror() -> void:
	var mirror := MirrorReflection.new(player, MIRROR_GLASS, MIRROR_NEAR_FEET, MIRROR_NEAR_IMAGE,
			MIRROR_NEAR_SCALE, MIRROR_CLIMB)
	mirror.name = "Reflection"
	$Ground.add_child(mirror)


func _begin() -> void:
	for zone: StoryZone in [_stairs_zone, _mirror_zone, _back_door_zone]:
		zone.enabled = false
	for prop: StoryProp in [_cabinet, _by_sink, _hook, _phone, _follow_spot]:
		prop.set_interactive(false)
	_towel.set_present(false)
	_groceries.set_present(false)
	_worn_paint.visible = get_stage() == &"2002"
	_window_dim.visible = get_stage() == &"evening"
	_plates.set_present(false)
	_alex.set_present(false)
	_hook.set_present(get_stage() == &"2002")
	_phone.set_present(get_stage() != &"2002")
	for way_out: StoryZone in [_stairs_zone, _back_door_zone]:
		way_out.add_to_group(Player.EXIT_GROUP)
	_stairs_zone.entered.connect(func(_p: Player) -> void: _go_upstairs())
	match get_stage():
		&"morning":
			await _morning()
		&"bag":
			await _bag()
		&"2002":
			await _twelve_years_later()
		_:
			await _evening()


# --- 4 / The kitchen phone ------------------------------------------------------------

func _evening() -> void:
	_keys.set_present(false)
	_phone.set_interactive(true)
	_phone.used.connect(func(_by: Node2D) -> void: _call_home())
	MusicManager.play(EVENING_CUE, EVENING_FADE, EVENING_DB)
	await fade_in(1.0)
	# Ettore comes in with a bag of groceries and hooks his keys by the door.
	_carry_groceries(true)
	pose(_ettore, &"carry", false, true)
	await _ettore.walk_to(Vector2(145, 190), 60.0)
	_ettore.face(Direction8.NORTH)
	await wait(0.3)
	_keys.set_present(true)
	PlaceholderSfx.play(self, &"keys", -14.0)
	await wait(0.4)
	await _ettore.walk_to(AT_THE_COUNTER, 60.0)
	await _set_the_groceries_down()
	unlock()
	await _ettore.walk_to(Vector2(240, 226), 60.0)
	await _ettore.walk_to(Vector2(604, 200), 60.0)
	_ettore.set_present(false)


## The bag in Ettore's arms on the way in: the same art that ends up on the
## counter.
func _carry_groceries(value: bool) -> void:
	var held: Node = _ettore.get_node_or_null(^"Groceries")
	if held != null:
		held.free()
	if not value:
		return
	var bag := Sprite2D.new()
	bag.name = "Groceries"
	bag.texture = load(GROCERIES)
	bag.position = IN_HIS_ARMS
	_ettore.add_child(bag)


## From his arms up onto the worktop, where it stays when he walks away.
func _set_the_groceries_down() -> void:
	_carry_groceries(false)
	_groceries.set_present(true)
	var rests_at: Vector2 = _groceries.art_sprite.position
	_groceries.art_sprite.position = (_ettore.global_position + IN_HIS_ARMS - _groceries.global_position
			- _groceries.art_sprite.texture.get_size() / 2.0)
	var over: Tween = create_tween()
	over.tween_property(_groceries.art_sprite, ^"position", rests_at, 0.35).set_ease(Tween.EASE_OUT)
	await over.finished
	unpose(_ettore)
	_ettore.face(Direction8.NORTH)
	PlaceholderSfx.play(self, &"bump", -18.0)
	await wait(0.4)


## Dial home. The empty beat after "Where is it?" is the player's to advance.
func _call_home() -> void:
	if is_locked() or GameState.is_flag_set(&"pro_called_home"):
		return
	GameState.set_flag(&"pro_called_home")
	lock()
	PlaceholderSfx.play(self, &"click", -12.0)
	await say(&"start")
	PlaceholderSfx.play(self, &"bump", -8.0)
	await say(&"farther_away")
	await say(&"dad")
	await say(&"beat")
	await say(&"tomorrow")
	# Hang up.
	PlaceholderSfx.play(self, &"click", -10.0)
	await wait(0.6)
	await say(&"upstairs")
	_stairs_zone.enabled = true
	unlock()


func _go_upstairs() -> void:
	match get_stage():
		&"bag":
			go_to(ALEX_ROOM, &"door", &"bag")
		_:
			MusicManager.stop(BEFORE_THE_STEREO)
			go_to(ALEX_ROOM, &"door", &"evening")


# --- 6 / The ride ---------------------------------------------------------------------------

func _morning() -> void:
	# The morning after the news is quiet, on purpose.
	MusicManager.stop(0.0)
	_ettore.set_present(false)
	_phone.set_interactive(true)
	_phone.used.connect(func(_by: Node2D) -> void: _pick_up_phone())
	_ettore.talked.connect(_on_ettore_approached)
	await fade_in(1.4)
	unlock()
	await wait(3.0)
	# Ettore comes down.
	_ettore.global_position = Vector2(604, 200)
	_ettore.reset_physics_interpolation()
	_ettore.set_present(true)
	await _ettore.walk_to(Vector2(380, 226), 60.0)
	_ettore.face(Direction8.to_index(player.global_position - _ettore.global_position))
	_ettore_waiting = true


func _physics_process(_delta: float) -> void:
	if _dial_tone != null and (_phone_guard.take(&"interact") or Input.is_action_just_pressed(&"cancel")):
		_put_phone_back()
	elif _ettore_waiting and not is_locked() and player.global_position.distance_to(_ettore.global_position) < 52.0:
		_on_ettore_approached()


## A dial tone, until the player puts it back.
func _pick_up_phone() -> void:
	if is_locked() or _dial_tone != null:
		return
	player.lock_controls(&"phone")
	_phone_guard.arm(&"interact")
	PlaceholderSfx.play(self, &"click", -12.0)
	_dial_tone = PlaceholderSfx.play(self, &"dial_tone", -16.0)


func _put_phone_back() -> void:
	_dial_tone.queue_free()
	_dial_tone = null
	PlaceholderSfx.play(self, &"click", -10.0)
	await get_tree().physics_frame
	player.unlock_controls(&"phone")


func _on_ettore_approached() -> void:
	if not _ettore_waiting or is_locked():
		return
	_ettore_waiting = false
	lock()
	player.facing = Direction8.snap(_ettore.global_position - player.global_position)
	await say(&"start", RIDE)
	# Ettore takes his keys off the hook.
	lock()
	await _ettore.walk_to(Vector2(160, 190), 70.0)
	_ettore.face(Direction8.NORTH)
	await wait(0.3)
	_keys.set_present(false)
	PlaceholderSfx.play(self, &"keys", -16.0)
	await wait(0.3)
	_ettore.face(Direction8.to_index(player.global_position - _ettore.global_position))
	await say(&"keys", RIDE)
	await go_to(SERGIO_ROOM, &"door", &"packing", 1.0)


# --- Back with the bag --------------------------------------------------------------------------------

func _bag() -> void:
	_keys.set_present(false)
	_ettore.set_present(false)
	carry("BAG")
	_stairs_zone.enabled = true
	# The house comes back up with him; it runs on upstairs, unbroken.
	MusicManager.play(BAG_CUE, HOUSE_CUE_FADE)
	await fade_in(1.0)
	unlock()


# --- 7 / Twelve years later ------------------------------------------------------------------------------

func _twelve_years_later() -> void:
	# The keys were the cut; the house cue comes in under them.
	MusicManager.stop(0.0)
	MusicManager.play(REPRISE_CUE, HOUSE_CUE_FADE)
	# Ettore has his own 2002 art.
	var ettore_2002: SpriteFrames = load(CAST_DIR + "ettore_2002_frames.tres")
	_ettore.frames = ettore_2002
	(_ettore.get_node(^"%Sprite") as AnimatedSprite2D).sprite_frames = ettore_2002
	(_ettore.get_node(^"%Sprite") as AnimatedSprite2D).play()
	_keys.set_present(false)
	_hook.set_interactive(true)
	_alex.frames = load(ADULT_ALEX)
	_alex.get_node(^"%Sprite").set(&"sprite_frames", _alex.frames)
	(_alex.get_node(^"%Sprite") as AnimatedSprite2D).modulate = Color.WHITE
	(_alex.get_node(^"%Sprite") as AnimatedSprite2D).offset = Vector2(0, -32)
	_alex.set_present(true)
	_alex.face(Direction8.NORTH)
	_ettore.global_position = AT_THE_SINK
	_ettore.reset_physics_interpolation()
	_wash()
	_cabinet.interactable.prompt_verb = "Get plates"
	_by_sink.interactable.prompt_verb = "Set down"
	_hook.interactable.prompt_verb = "Hang keys"
	_hook.used.connect(func(_by: Node2D) -> void: _hang_keys())
	_mirror_zone.entered.connect(func(_p: Player) -> void: _pass_the_mirror())
	_alex.talked.connect(_check_watch)
	_cabinet.used.connect(func(_by: Node2D) -> void: _pick_up_plates())
	_by_sink.used.connect(func(_by: Node2D) -> void: _put_plates_down())
	_towel.interactable.prompt_verb = "Dry dishes"
	_follow_spot.interactable.prompt_verb = "Follow Alex"
	_towel.used.connect(func(_by: Node2D) -> void: _stay_at_sink())
	_follow_spot.used.connect(func(_by: Node2D) -> void: _follow_alex())
	_back_door_zone.entered.connect(func(_p: Player) -> void: _out_the_back_door())
	if GameState.is_flag_set(&"pro_complete"):
		_after_the_chapter()
	elif GameState.is_flag_set(&"pro_keys_hung"):
		_resume_the_chapter()
	await fade_in(0.01)
	unlock()


## A save from partway through (Continue): as far along as it was, with
## nothing said twice.
func _resume_the_chapter() -> void:
	_keys.set_present(true)
	_hook.set_interactive(false)
	_mirror_zone.enabled = not GameState.is_flag_set(&"pro_mirror_passed")
	if not GameState.is_flag_set(&"pro_plates_held"):
		_cabinet.set_interactive(true)
		return
	_mirror_zone.enabled = false
	_alex.set_talkable(false)
	_alex.global_position = AT_THE_PHONE
	_alex.reset_physics_interpolation()
	_alex.face(Direction8.EAST)
	if GameState.is_flag_set(&"pro_plates_down"):
		_show_the_stack()
	else:
		carry("GOOD PLATES")
		_by_sink.set_interactive(true)


## Arms up at the basin, his back to the room.
func _wash() -> void:
	_ettore.face(Direction8.NORTH)
	pose(_ettore, &"reach_back")


func _hang_keys() -> void:
	if GameState.is_flag_set(&"pro_keys_hung"):
		return
	GameState.set_flag(&"pro_keys_hung")
	lock()
	_keys.set_present(true)
	PlaceholderSfx.play(self, &"keys", -6.0)
	_hook.set_interactive(false)
	_cabinet.set_interactive(true)
	await _swing_the_keys()
	await _ask_for_the_plates()
	unlock()
	_mirror_zone.enabled = true


## The keys swing on the hook and settle, so they're seen and heard before
## anyone speaks.
func _swing_the_keys() -> void:
	var art: Sprite2D = _keys.art_sprite
	var home: Vector2 = art.position
	var swing: Tween = create_tween()
	for offset: float in [2.0, -2.0, 1.0, -1.0, 0.0]:
		swing.tween_property(art, ^"position", home + Vector2(offset, 0.0), 0.15)
	await swing.finished


## Ettore, still at the sink, with a look up at the cupboard. Said once.
func _ask_for_the_plates() -> void:
	if GameState.is_flag_set(&"pro_plates_asked"):
		return
	lock()
	await wait(0.4)
	unpose(_ettore)
	_ettore.face(Direction8.to_index(CUPBOARD - _ettore.global_position))
	await say(&"plates_ask", LATER)
	lock()
	GameState.set_flag(&"pro_plates_asked")
	_wash()
	unlock()


## Sergio stops beside Alex, lifts one foot and rubs a scuff off a white
## sneaker with his thumb. Alex is still working on the tie.
func _pass_the_mirror() -> void:
	if GameState.is_flag_set(&"pro_mirror_passed") or is_locked():
		return
	GameState.set_flag(&"pro_mirror_passed")
	lock()
	await walk_player_to(Vector2(522, 191), 80.0, Vector2.UP)
	await wait(0.4)
	var sprite: Node2D = player.get_node(^"%Sprite")
	var rub: Tween = create_tween()
	rub.tween_property(sprite, ^"position:y", -3.0, 0.2)
	for i: int in 3:
		rub.tween_property(sprite, ^"position:x", 1.0, 0.12)
		rub.tween_property(sprite, ^"position:x", -1.0, 0.12)
	rub.tween_property(sprite, ^"position", Vector2.ZERO, 0.2)
	await rub.finished
	await wait(0.4)
	unlock()


## Optional. Check your watch, while Alex is still at the tie.
func _check_watch() -> void:
	_alex.face(Direction8.NORTH)
	if not GameState.is_flag_set(&"pro_mirror_passed") or GameState.is_flag_set(&"pro_plates_held") or GameState.is_flag_set(&"pro_watch_checked"):
		return
	GameState.set_flag(&"pro_watch_checked")
	await say(&"start", LATER)
	_alex.face(Direction8.NORTH)


## Pick up the good plates. Alex answers the phone in the next room.
func _pick_up_plates() -> void:
	if is_locked() or GameState.is_flag_set(&"pro_plates_held"):
		return
	GameState.set_flag(&"pro_plates_held")
	_cabinet.set_interactive(false)
	_mirror_zone.enabled = false
	lock()
	carry("GOOD PLATES")
	await wait(0.4)
	PlaceholderSfx.play(self, &"ring", -14.0)
	_alex.set_talkable(false)
	await _alex.walk_to(AT_THE_PHONE, 80.0)
	_alex.face(Direction8.EAST)
	await say(&"phone", LATER)
	_by_sink.set_interactive(true)
	unlock()


## Put the plates by the sink. Ettore offers a towel. The press that sets them
## down does nothing else: the towel and the way after Alex are two places to
## go, each with its own prompt, and nothing is chosen until one is used.
func _put_plates_down() -> void:
	if is_locked() or not GameState.is_flag_set(&"pro_plates_held") or GameState.is_flag_set(&"pro_plates_down"):
		return
	GameState.set_flag(&"pro_plates_down")
	lock()
	carry("")
	_show_the_stack()
	PlaceholderSfx.play(self, &"bump", -20.0)
	unpose(_ettore)
	_ettore.face(Direction8.to_index(player.global_position - _ettore.global_position))
	await wait(0.4)
	while Input.is_action_pressed(&"interact"):
		await get_tree().physics_frame
	unlock()


## The stack on the counter, a towel held out, and the way after Alex.
func _show_the_stack() -> void:
	_plates.set_present(true)
	_plates.set_label("GOOD PLATES")
	_by_sink.set_interactive(false)
	_towel.set_present(true)
	_follow_spot.set_interactive(true)
	var arrow := StageMarker.new()
	arrow.name = "FollowMarker"
	arrow.position = AT_THE_PHONE + Vector2(0, -88)
	add_child(arrow)
	arrow.start(4.0)


func _stay_at_sink() -> void:
	if is_locked() or GameState.is_flag_set(&"pro_kitchen_choice"):
		return
	GameState.set_flag(&"pro_kitchen_choice", "stay")
	_follow_spot.set_interactive(false)
	lock()
	_towel.set_present(false)
	unpose(_ettore)
	await _ettore.walk_to(AT_THE_SINK, 60.0)
	await walk_player_to(DRYING, 80.0, Vector2.UP)
	_wash()
	# Ettore washes. Sergio dries. On the second plate, Alex comes back
	# through the kitchen.
	await wait(2.0)
	_plates.set_label("GOOD PLATES (ONE DRY)")
	await wait(0.6)
	await _alex_crosses_the_kitchen()
	_plates.set_label("GOOD PLATES (TWO DRY)")
	await wait(1.2)
	await _end_prologue()


func _alex_crosses_the_kitchen() -> void:
	await _alex.walk_to(Vector2(420, 240), 70.0)
	await _alex.walk_to(Vector2(112, 204), 70.0)


func _follow_alex() -> void:
	if is_locked() or GameState.is_flag_set(&"pro_kitchen_choice"):
		return
	GameState.set_flag(&"pro_kitchen_choice", "follow")
	_follow_spot.set_interactive(false)
	_towel.set_present(false)
	lock()
	await walk_player_to(FOLLOWS_TO, 80.0, Vector2.RIGHT)
	_alex.face(Direction8.to_index(player.global_position - _alex.global_position))
	await say(&"busy", LATER)
	# Sergio looks down at the stack of plates he just put down.
	lock()
	player.facing = Direction8.snap(_plates.global_position - player.global_position)
	await wait(0.8)
	await say(&"apparently", LATER)
	lock()
	await wait(0.8)
	await _end_prologue()


## End the prologue here: Chapter One, "The Good Plates". Then the back door
## leads into the 2002 walkaround after a location cut.
func _end_prologue() -> void:
	# Once only: set before the first await, and nothing left to re-trigger.
	if GameState.is_flag_set(&"pro_complete"):
		return
	GameState.set_flag(&"pro_complete")
	_retire_the_chapter()
	PrologueMemory.capture()
	await fade_out(1.2)
	var card := VBoxContainer.new()
	card.name = "ChapterCard"
	card.set_anchors_preset(Control.PRESET_FULL_RECT)
	card.alignment = BoxContainer.ALIGNMENT_CENTER
	for line: String in _chapter_lines():
		var label := Label.new()
		label.text = line
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override(&"font_size", 12 if card.get_child_count() == 0 else 20)
		label.add_theme_color_override(&"font_color", Color("#ffebcc"))
		card.add_child(label)
	card.modulate.a = 0.0
	get_node(^"Fade").add_child(card)
	var show: Tween = create_tween()
	show.tween_property(card, ^"modulate:a", 1.0, 1.0)
	show.tween_interval(2.6)
	show.tween_property(card, ^"modulate:a", 0.0, 1.0)
	await show.finished
	card.queue_free()
	_back_door_zone.enabled = true
	await fade_in(1.0)
	unlock()


## Turns off everything that leads to the chapter card.
func _retire_the_chapter() -> void:
	_mirror_zone.enabled = false
	_towel.set_present(false)
	for prop: StoryProp in [_cabinet, _by_sink, _hook, _follow_spot]:
		prop.set_interactive(false)


## A save made after the chapter card (Continue): the kitchen as it was left,
## keys hung, plates down, the back door open.
func _after_the_chapter() -> void:
	_retire_the_chapter()
	_keys.set_present(true)
	_plates.set_present(true)
	_back_door_zone.enabled = true
	if str(GameState.get_flag(&"pro_kitchen_choice", "")) == "stay":
		_plates.set_label("GOOD PLATES (TWO DRY)")
		_alex.global_position = Vector2(112, 204)
	else:
		_plates.set_label("GOOD PLATES")
		_alex.global_position = AT_THE_PHONE
		_alex.face(Direction8.EAST)
	_ettore.reset_physics_interpolation()
	_alex.reset_physics_interpolation()


## The chapter card's lines, from the "chapter" section of the script file.
func _chapter_lines() -> PackedStringArray:
	var lines := PackedStringArray()
	var script: DialogueScript = DialogueScript.load_file(LATER)
	for step: Dictionary in script.sections.get(&"chapter", []):
		if step.get("kind") == DialogueScript.Kind.LINE:
			lines.append(str(step["text"]))
	return lines


func _out_the_back_door() -> void:
	go_to(TravelHome.SCENE, &"", &"done", 1.0)

