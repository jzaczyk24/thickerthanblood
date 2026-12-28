extends RefCounted
## Plays the prologue the way a player does, through real input presses,
## real scene changes and the real dialogue box. Used by the unit tests
## (tests/unit/test_prologue.gd) and the rendered playthrough
## (tests/smoke/prologue_smoke.gd). Long walks are shortened by placing
## the player next to what they'd walk to; everything else is played.
##
## Options for [method run]: ride ("come_up" or "wait"), socks_first (bool),
## take_tape (bool), exit ("stay" or "follow"), watch (bool), tapes (Array of
## 0/1 picks from the crate), shoes (bool), baker (bool), lesson (bool: the
## boxing lesson by the stove; dad_again needs it), hockey_goal (bool: score
## to end the shift, else wait for the car).
##
## With [member walking] on, nothing is placed: every approach is walked with
## held move actions along a planned route (tests/support/walker.gd), the way
## a player gets there. A route that can't reach its target is a failure
## listed in [member walk_misses]; the walk then places the player so the
## rest of the route still gets checked.

const P := preload("res://src/levels/prologue/prologue_scene.gd")

## Where to stand in the Morales kitchen: by Dad and the board, at the garage
## door, on the way back past Mom, and on the mat.
const GARAGE_YARD: Vector2 = Vector2(272, 236)
const GARAGE_DOOR: Vector2 = Vector2(90, 186)
const GARAGE_MOM: Vector2 = Vector2(200, 240)
const GARAGE_MAT: Vector2 = Vector2(320, 352)
## In Malba: the foot of the stairs and of the garden door.
const MALBA_STAIRS: Vector2 = Vector2(606, 196)
const MALBA_BACK_DOOR: Vector2 = Vector2(78, 196)

var tree: SceneTree
## Called with a beat name at moments worth a screenshot.
var on_beat: Callable = func(_name: String) -> void: pass
## Every line shown, as "Speaker: text", in order.
var transcript: PackedStringArray = []
var failures: PackedStringArray = []
## Walk every approach with real input instead of placing the player.
var walking: bool = false
## Approaches the walk couldn't make on foot (each also a failure).
var walk_misses: PackedStringArray = []
## Carry on past a failure (the QA playthrough wants every problem listed).
var keep_going: bool = false
var _walker: RefCounted


func _init(scene_tree: SceneTree) -> void:
	tree = scene_tree
	_walker = (load("res://tests/support/walker.gd") as GDScript).new(scene_tree)


## Pixels walked with real input so far (walking mode).
func distance_walked() -> float:
	return _walker.get(&"distance_walked")


## Gets the player to [param at], on foot when [member walking], and turns
## them to [param facing]. Returns false if the walk couldn't get there (the
## player is then placed, and the miss recorded).
func go_to(at: Vector2, facing: Vector2 = Vector2.ZERO) -> bool:
	var p: Player = player()
	if not walking:
		p.global_position = at
		if facing != Vector2.ZERO:
			p.facing = facing
		p.reset_physics_interpolation()
		await frames(3)
		return true
	var where: String = tree.current_scene.scene_file_path.get_file() if tree.current_scene else "?"
	var why: String = await _walker.call(&"walk_to", p, at)
	var ok: bool = why.is_empty()
	if not ok:
		walk_misses.append("%s: %s" % [where, why])
		fail("couldn't walk there: %s: %s" % [where, why])
		if level() != null and level().player.is_inside_tree():
			p = player()
			p.global_position = at
			p.reset_physics_interpolation()
			await frames(3)
	if facing != Vector2.ZERO and level() != null:
		await _walker.call(&"face", player(), facing)
	return ok


func fail(message: String) -> void:
	failures.append(message)
	push_error("walkthrough: " + message)


func level() -> PrologueScene:
	return tree.current_scene as PrologueScene


func player() -> Player:
	return level().player


## The clock the waits below give up by. A film renders slower than real
## time, so it counts game time instead.
func now_ms() -> int:
	if OS.has_feature("movie"):
		return Engine.get_physics_frames() * 1000 / Engine.physics_ticks_per_second
	return Time.get_ticks_msec()


func frames(count: int) -> void:
	for i: int in count:
		await tree.physics_frame


## Waits until [param path] is the current scene and the player can move.
func arrive(path: String, max_seconds: float = 30.0) -> bool:
	var start: int = now_ms()
	while now_ms() - start < max_seconds * 1000.0:
		var scene: Node = tree.current_scene
		if scene != null and scene.scene_file_path == path and scene.is_node_ready() and (scene as Level).player.controls_enabled:
			await frames(2)
			return true
		await tree.physics_frame
	fail("never got control in %s" % path)
	return false


## Waits until [param path] is the current scene, ready.
func reach(path: String, max_seconds: float = 40.0) -> bool:
	var start: int = now_ms()
	while now_ms() - start < max_seconds * 1000.0:
		var scene: Node = tree.current_scene
		if scene != null and scene.scene_file_path == path and scene.is_node_ready():
			await frames(2)
			return true
		await tree.physics_frame
	fail("never reached %s" % path)
	return false


## Waits until the player can move again (a staged moment finished).
func until_free(max_seconds: float = 30.0) -> bool:
	var start: int = now_ms()
	while now_ms() - start < max_seconds * 1000.0:
		if level() != null and player().controls_enabled and not level().dialogue_box.is_open():
			await frames(2)
			if player().controls_enabled and not level().dialogue_box.is_open():
				return true
		await tree.physics_frame
	fail("player stayed locked in %s" % (tree.current_scene.scene_file_path if tree.current_scene else "?"))
	return false


## Waits until the dialogue box opens.
func until_talking(max_seconds: float = 30.0) -> bool:
	var start: int = now_ms()
	while now_ms() - start < max_seconds * 1000.0:
		if level() != null and level().dialogue_box.is_open():
			return true
		await tree.physics_frame
	fail("no dialogue in %s" % tree.current_scene.scene_file_path)
	return false


## Answers whatever is said until the player can move again.
func settle(max_seconds: float = 30.0) -> bool:
	var start: int = now_ms()
	var calm: int = 0
	while now_ms() - start < max_seconds * 1000.0:
		var scene: PrologueScene = level()
		if scene != null and scene.is_node_ready() and scene.dialogue_box.is_open():
			await talk()
			calm = 0
			continue
		if scene != null and scene.is_node_ready() and scene.player.controls_enabled:
			calm += 1
			if calm >= 6:
				return true
		else:
			calm = 0
		await tree.physics_frame
	fail("never settled in %s" % (tree.current_scene.scene_file_path if tree.current_scene else "?"))
	return false


func press(action: StringName) -> void:
	Input.action_press(action)
	await tree.physics_frame
	await tree.physics_frame
	Input.action_release(action)
	await tree.physics_frame
	await tree.physics_frame


## Clicks through the open conversation; picks [param choices] in order
## (indexes into each menu as it appears).
func talk(choices: Array = []) -> void:
	var box: DialogueBox = level().dialogue_box
	var picks: Array = choices.duplicate()
	var guard: int = 0
	var last: String = ""
	while is_instance_valid(box) and box.is_open() and guard < 400:
		guard += 1
		if box.is_choosing():
			var pick: int = picks.pop_front() if not picks.is_empty() else 0
			for i: int in pick:
				await press(&"move_down")
			transcript.append("> choice %d" % pick)
			await press(&"interact")
			continue
		var speaker: Label = box.get_node(^"%Speaker")
		var text: Label = box.get_node(^"%Text")
		var line: String = (speaker.text + ": " if speaker.visible and not speaker.text.is_empty() else "") + text.text
		if line != last:
			transcript.append(line)
			last = line
		# One press per look: a "reveal" press can land after the reveal
		# finished on its own and advance instead, so look again after each.
		await press(&"interact")
	await frames(2)


## Faces whatever is at [param target] from [param side] of it and presses
## interact. [param half] is half the target's interact area.
func use(target: Vector2, half: Vector2, side: Vector2 = Vector2.DOWN) -> void:
	var reach: float = absf(side.x) * half.x + absf(side.y) * half.y
	await go_to(target + side * (reach + 10.0) + Vector2(0, 8), -side)
	await press(&"interact")


## Walks into whatever is at [param target] from [param side] with real
## movement, until something stops him or his chest is inside its interact
## area (point-blank range, QA 2026-12-20), then presses interact.
func walk_into(target: Vector2, half: Vector2, side: Vector2 = Vector2.DOWN) -> void:
	var reach: float = absf(side.x) * half.x + absf(side.y) * half.y
	await go_to(target + side * (reach + 10.0) + Vector2(0, 8), -side)
	var p: Player = player()
	var action: StringName = {Vector2.DOWN: &"move_up", Vector2.UP: &"move_down", Vector2.LEFT: &"move_right",
			Vector2.RIGHT: &"move_left"}[side]
	var last: Dictionary = {"at": p.global_position, "still": 0}
	await hold(action, func() -> bool:
		var chest: Vector2 = p.global_position + Vector2(0, -8)
		var inside: bool = absf(chest.x - target.x) < half.x - 2.0 and absf(chest.y - target.y) < half.y - 2.0
		last["still"] = int(last["still"]) + 1 if p.global_position.distance_to(last["at"]) < 0.2 else 0
		last["at"] = p.global_position
		return inside or int(last["still"]) >= 4, 180)
	p.facing = -side
	await frames(2)
	await press(&"interact")


func use_prop(prop: StoryProp, side: Vector2 = Vector2.DOWN) -> void:
	await use(prop.global_position + Vector2(0, -minf(prop.size.y, 16.0) / 2.0), prop.reach / 2.0, side)


func use_npc(npc: Npc, side: Vector2 = Vector2.DOWN) -> void:
	await use(npc.global_position + Vector2(0, -8), Vector2(20, 20), side)


func use_cart(cart: HandTruck) -> void:
	await use(cart.global_position + Vector2(0, -10), Vector2(18, 18), Vector2.DOWN)


## Puts the player at [param at] (the cart comes along if pushed).
func place(at: Vector2, facing: Vector2 = Vector2.ZERO) -> void:
	await go_to(at, facing)
	await frames(1)


## Holds [param action] until [param done] is true or [param max_frames] pass.
func hold(action: StringName, done: Callable, max_frames: int = 600) -> void:
	Input.action_press(action)
	for i: int in max_frames:
		await tree.physics_frame
		if done.call():
			break
	Input.action_release(action)
	await frames(2)


func node(name: String) -> Node:
	return level().get_node("%" + name)


func flag(name: StringName) -> bool:
	return GameState.is_flag_set(name)


# --- The whole route ------------------------------------------------------------------

func run(options: Dictionary = {}) -> void:
	var steps: Array[Callable] = [
		garage.bind(options), street.bind(options), kitchen_evening, left_channel.bind(options),
		morning.bind(options), packing.bind(options), bakery_stop, drawer, twelve_years_later.bind(options),
	]
	for step: Callable in steps:
		await step.call()
		if not failures.is_empty() and not keep_going:
			return


func garage(options: Dictionary) -> void:
	if not await arrive(P.MORALES_HOUSE):
		return
	on_beat.call("1_kitchen_start")
	if options.get("shoes", true):
		await use_prop(node("Shoes"), Vector2.LEFT)
		await settle()
		if not flag(&"pro_shoes_seen"):
			fail("didn't look at the shoes")
	# Toward Dad and the board: "Get that end, would you?"
	await place(GARAGE_YARD)
	await settle()
	await use_prop(node("Board"), Vector2.DOWN)
	await settle()
	if not flag(&"pro_hand_truck_asked"):
		fail("never asked for the hand truck")
	on_beat.call("1_board_on_chairs")
	if options.get("lesson", true):
		await lesson()
		if options.get("dad_again", true):
			await use_npc(node("Dad"), Vector2.LEFT)
			await settle()
	await place(GARAGE_DOOR, Vector2.UP)
	if not flag(&"pro_garage_checked"):
		fail("garage not checked")
	await place(GARAGE_MOM)
	await settle()
	if not flag(&"pro_mom_hint"):
		fail("Mom never said where the hand truck is")
	on_beat.call("1_way_out")
	await place(GARAGE_MAT, Vector2.DOWN)


## Dad's palms by the stove: left, left, right. The first right sails past;
## the second lands.
func lesson() -> void:
	await use_npc(node("Dad"), Vector2.UP)
	var lvl: PrologueScene = level()
	for attempt: int in 2:
		if not await _until(func() -> bool: return lvl.get(&"drill") != null and int(lvl.get(&"lesson_tries")) == attempt + 1, 20.0):
			fail("the palms never came up (try %d)" % (attempt + 1))
			return
		await frames(20)
		for action: StringName in [&"move_left", &"move_left", &"move_right"]:
			await press(action)
			await frames(26)
		if attempt == 0:
			on_beat.call("1_sailing_past")
	await until_free()
	if not flag(&"pro_lesson_done"):
		fail("the right never landed")
	on_beat.call("1_coffee_ready")


func _until(done: Callable, max_seconds: float) -> bool:
	var start: int = now_ms()
	while now_ms() - start < max_seconds * 1000.0:
		if done.call():
			return true
		await tree.physics_frame
	return false


## "Car!": take a shift, CAR!, both posts to the curb, GAME ON!, the net
## back, the sticks handed off.
func street_hockey(options: Dictionary) -> void:
	await place(Vector2(305, 280), Vector2.RIGHT)
	var lvl: PrologueScene = level()
	if not await until_talking(10.0):
		fail("no kid called out")
		return
	await talk()
	if not await _until(func() -> bool: return int(lvl.get(&"hockey")) == 1 and player().controls_enabled, 10.0):
		fail("never took a shift")
		return
	await frames(10)
	on_beat.call("2_street_hockey")
	if options.get("hockey_goal", true):
		var puck: Node2D = node("Puck")
		for shot: int in 4:
			if lvl.get(&"goals") > 0:
				break
			await place(puck.global_position + Vector2(0, -12), Vector2.DOWN)
			await frames(60)
	if not await until_talking(20.0):
		return
	transcript.append("(CAR)")
	await settle()
	on_beat.call("2_car")
	if options.get("stop_at_car", false):
		return
	var post: Node2D = node("PostWest")
	await use_prop(post as StoryProp, Vector2.UP)
	if not await _until(func() -> bool: return int(lvl.get(&"hockey")) == 3, 10.0):
		fail("couldn't take the post")
		return
	await hold(&"move_up", func() -> bool: return int(lvl.get(&"hockey")) != 3, 600)
	on_beat.call("2_goal_at_the_curb")
	if not await until_talking(15.0):
		return
	await settle()
	post = node("PostEast")
	await use_prop(post as StoryProp, Vector2.UP)
	if not await _until(func() -> bool: return int(lvl.get(&"hockey")) == 3, 10.0):
		fail("couldn't take the post to put the net back")
		return
	await hold(&"move_down", func() -> bool: return flag(&"pro_goal_back"), 600)
	if not await until_talking(20.0):
		return
	await settle()
	if not flag(&"pro_hockey_done"):
		fail("the game never finished")


func street(options: Dictionary) -> void:
	if not await reach(P.STREET):
		return
	on_beat.call("2_alex_outside")
	await settle()
	if MusicManager.get_current_key() != &"150th_street":
		fail("150th Street isn't playing when Alex falls in (%s)" % MusicManager.get_current_key())
	await street_hockey(options)
	if not failures.is_empty() and not keep_going:
		return
	await use_npc(node("Lou"), Vector2.DOWN)
	await settle()
	var cart: HandTruck = node("HandTruck")
	await use_cart(cart)
	if not cart.is_pushed():
		fail("couldn't take the hand truck")
		return
	on_beat.call("2_fridge_on_the_sidewalk")
	await hold(&"move_up", func() -> bool: return tree.current_scene == null or tree.current_scene.scene_file_path != P.STREET, 300)
	await landing()
	if not await reach(P.STREET):
		return
	await settle()
	on_beat.call("2_cart_back_down")
	cart = node("HandTruck")
	await use_cart(cart)
	if options.get("baker", true):
		await push_into(Vector2(832, 290), P.BAKERY)
		await settle()
		if not flag(&"pro_baker_joke"):
			fail("no word from the baker")
		await push_into(Vector2(166, 250), P.STREET)
		await settle()
		cart = node("HandTruck")
	# Three fifty-eight.
	await place(Vector2(1220, 300), Vector2.RIGHT)
	await use_prop(node("SellerSpot"), Vector2.DOWN)
	await settle()
	on_beat.call("3_seller_stoop")
	await use_prop(node("Stereo"), Vector2.DOWN)
	# Ettore drives up and gets out.
	await settle()
	await use_cart(cart)
	if cart.cargo != HandTruck.Cargo.STEREO or not cart.is_pushed():
		fail("the stereo isn't on the cart")
	await place(Vector2(1000, 284), Vector2.LEFT)
	on_beat.call("3_ettore_pulled_up")
	await place(Vector2(840, 284), Vector2.LEFT)
	await settle()
	await use_prop(node("Trunk"), Vector2.UP)
	await settle()
	if not flag(&"pro_trunk_tried"):
		fail("didn't try the trunk")
	await push_into(Vector2(832, 290), P.BAKERY)
	await settle()
	await use_prop(node("CounterSpot"), Vector2.DOWN)
	await settle()
	if not flag(&"pro_cart_at_bakery"):
		fail("the cart isn't against the bakery window")
	on_beat.call("3_cart_at_the_window")
	await place(Vector2(166, 250), Vector2.UP)
	await hold(&"move_up", func() -> bool: return tree.current_scene != null and tree.current_scene.scene_file_path == P.STREET, 120)
	if not await reach(P.STREET):
		return
	await settle()
	await use_prop(node("CarDoor"), Vector2.UP)


## Pushes up from [param at] until the scene is [param path].
func push_into(at: Vector2, path: String) -> void:
	await place(at, Vector2.UP)
	await hold(&"move_up", func() -> bool: return tree.current_scene == null or tree.current_scene.scene_file_path == path, 300)
	await reach(path)


## Up Lou's stairs: in from the lower right, across the landing, "Hold it."
## with the stick still held, then on to the next flight.
func landing() -> void:
	if not await reach(P.LOU_LANDING):
		return
	await settle()
	on_beat.call("2_landing")
	var lvl: PrologueScene = level()
	Input.action_press(&"move_left")
	await hold(&"move_up", func() -> bool: return lvl.dialogue_box.is_open(), 600)
	Input.action_release(&"move_left")
	if not flag(&"pro_landing_done"):
		fail("never reached the landing (stopped at %s)" % player().global_position)
		return
	on_beat.call("2_hold_it")
	Input.action_press(&"move_up")
	await talk()
	await frames(20)
	if player().controls_enabled:
		fail("movement resumed while the stick was still held on the landing")
	Input.action_release(&"move_up")
	await settle()
	await hold(&"move_left", func() -> bool: return flag(&"pro_fridge_done"), 600)
	if not flag(&"pro_fridge_done"):
		await hold(&"move_up", func() -> bool: return flag(&"pro_fridge_done"), 300)
	if not flag(&"pro_fridge_done"):
		fail("the fridge never got up the next flight (stopped at %s)" % player().global_position)


func kitchen_evening() -> void:
	if not await arrive(P.MALBA_HOUSE, 40.0):
		return
	on_beat.call("4_kitchen_evening")
	await use_prop(node("WallPhone"), Vector2.DOWN)
	await settle()
	if not flag(&"pro_called_home"):
		fail("never called home")
	await place(MALBA_STAIRS, Vector2.RIGHT)


func left_channel(options: Dictionary) -> void:
	if not await arrive(P.ALEX_ROOM):
		return
	on_beat.call("5_alex_room")
	await use_prop(node("Wire"), Vector2.DOWN)
	await settle()
	if not flag(&"pro_wire_held"):
		fail("Alex isn't holding the wire")
	for pick: int in options.get("tapes", [0, 1, 0]):
		await use_prop(node("Crate"), Vector2.DOWN)
		if await until_talking(5.0):
			await talk([pick])
		await frames(6)
		var expected: StringName = [&"cash_only", &"sutphin"][pick]
		if MusicManager.get_current_key() != expected:
			fail("tape %d plays %s, not %s" % [pick, MusicManager.get_current_key(), expected])
	await use_prop(node("CassetteCase"), Vector2.DOWN)
	await settle()
	await use_prop(node("Stereo"), Vector2.DOWN)
	await settle()
	if not flag(&"pro_turned_up"):
		fail("the volume never went up")
	on_beat.call("5_left_channel")
	await use_prop(node("Bed"), Vector2.DOWN)
	if await until_talking(30.0):
		on_beat.call("5_ettore_in_doorway")
		await talk()
	for i: int in 300:
		if flag(&"pro_turned_down"):
			break
		await tree.physics_frame
	await frames(4)
	if MusicManager.is_playing() or not flag(&"pro_turned_down"):
		fail("the music kept playing after Alex turned it down")
	await settle(60.0)


func morning(options: Dictionary) -> void:
	if not await arrive(P.MALBA_HOUSE, 40.0):
		return
	on_beat.call("6_kitchen_morning")
	await use_prop(node("WallPhone"), Vector2.DOWN)
	if level().get("_dial_tone") == null:
		fail("no dial tone")
	await press(&"interact")
	if level().get("_dial_tone") != null:
		fail("couldn't put the phone back")
	await settle()
	# Ettore comes down. Approach him.
	var start: int = now_ms()
	while not level().get("_ettore_waiting") and now_ms() - start < 20000:
		await tree.physics_frame
	await place(Vector2(352, 250))
	if await until_talking():
		await talk()
	if await until_talking():
		await talk([0 if options.get("ride", "come_up") == "come_up" else 1])


func packing(options: Dictionary) -> void:
	if not await arrive(P.SERGIO_ROOM):
		return
	on_beat.call("6_sergio_room")
	await use_prop(node("Tape"), Vector2.DOWN)
	await settle()
	if options.get("socks_first", false):
		await use_prop(node("Drawer"), Vector2.DOWN)
		await settle()
		await use_prop(node("Closet"), Vector2.DOWN)
	else:
		await use_prop(node("Closet"), Vector2.DOWN)
		await settle()
		await use_prop(node("Drawer"), Vector2.DOWN)
	await settle()
	if options.get("take_tape", true):
		await use_prop(node("Tape"), Vector2.DOWN)
		await settle()
	on_beat.call("6_packed")
	if not (flag(&"pro_shirts_packed") and flag(&"pro_socks_packed")):
		fail("not packed")
	await use_prop(node("Bag"), Vector2.RIGHT if options.get("ride", "come_up") == "come_up" else Vector2.LEFT)


func bakery_stop() -> void:
	if not await until_talking(40.0):
		return
	on_beat.call("6_car_still_parked")
	await talk()
	if not await reach(P.BAKERY):
		return
	await tree.create_timer(2.5).timeout
	on_beat.call("6_hand_truck_pickup")


func drawer() -> void:
	if not await arrive(P.MALBA_HOUSE, 60.0):
		return
	await place(MALBA_STAIRS, Vector2.RIGHT)
	# Alex says it as Sergio comes in, before he has control.
	if not await reach(P.ALEX_ROOM):
		return
	if not await until_talking(10.0):
		return
	await talk()
	await until_free()
	if not flag(&"pro_top_drawer"):
		fail("Alex didn't offer the top drawer")
	await use_prop(node("Dresser"), Vector2.DOWN)
	await frames(30)
	if MusicManager.get_current_key() != &"under_my_roof":
		fail("Under My Roof isn't playing at the drawer (%s)" % MusicManager.get_current_key())
	on_beat.call("6_top_drawer")


func twelve_years_later(options: Dictionary) -> void:
	if not await arrive(P.MALBA_HOUSE, 60.0):
		return
	if GameState.get_flag(P.STAGE_FLAG) != "2002":
		fail("not 2002")
	on_beat.call("7_back_door")
	await use_prop(node("KeyHook"), Vector2.DOWN)
	if not flag(&"pro_keys_hung"):
		fail("keys not on the hook")
	await settle()
	if not flag(&"pro_plates_asked"):
		fail("Ettore never asked for the plates")
	await place(Vector2(530, 196))
	await settle()
	if not flag(&"pro_mirror_passed"):
		fail("didn't stop at the mirror")
	on_beat.call("7_mirror")
	if options.get("watch", true):
		await use_npc(node("Alex"), Vector2.LEFT)
		await settle()
		if not flag(&"pro_watch_checked"):
			fail("no watch banter")
	await use_prop(node("Cabinet"), Vector2.DOWN)
	if await until_talking():
		on_beat.call("7_phone")
	await settle()
	await use_prop(node("BySink"), Vector2.DOWN)
	await frames(4)
	await until_free()
	if options.get("exit", "stay") == "stay":
		await use_prop(node("Towel"), Vector2.DOWN)
	else:
		await use_prop(node("FollowAlex"), Vector2.LEFT)
	var start: int = now_ms()
	while not flag(&"pro_complete") and now_ms() - start < 40000:
		if level().dialogue_box.is_open():
			await talk()
		await tree.physics_frame
	if not flag(&"pro_complete"):
		fail("the prologue never ended")
	await tree.create_timer(1.5).timeout
	on_beat.call("7_chapter_card")
	await settle()
	if not options.get("leave", true):
		return
	await place(MALBA_BACK_DOOR, Vector2.UP)
