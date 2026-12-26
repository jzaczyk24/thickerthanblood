extends SceneTree
## Instantiate the real encounter on local copies of the enemy resources.
## Export geometry for a staged illustration. Leave the combat data on disk alone.
const ART := "res://assets/sprites/pt06/"
const DEST := "res://docs/pt06/"

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var enemies: Array[CharacterData] = []
	for name: String in ["tough_guy_a","tough_guy_b","placeholder_enemy"]:
		var data: CharacterData = load("res://data/enemies/"+name+".tres").duplicate()
		data.battle_sprite_height = 64
		data.battle_frames = load(ART+name+".frames.tres")
		data.portrait = load(ART+name+"_portrait.png")
		for pose: StringName in [&"idle_e",&"pose_windup",&"pose_strike",&"pose_hit",&"pose_defeat"]:
			var frame := data.battle_frames.get_frame_texture(pose,0).get_image()
			assert(frame.get_size() == Vector2i(48,64) and frame.get_used_rect().has_area())
		if enemies.size() < 2:
			enemies.append(data)
	var scene: Node = load("res://src/combat/combat_scene.tscn").instantiate()
	var allies: Array[CharacterState] = [CharacterState.new(load("res://data/characters/alex.tres"))]
	scene.setup(enemies,CharacterState.new(load("res://data/characters/player.tres")),Inventory.new())
	scene.setup_party(allies)
	root.add_child(scene)
	await process_frame
	await process_frame
	scene.set_process(false)
	scene._refresh()
	var img := Image.create_empty(640,360,false,Image.FORMAT_RGBA8)
	img.fill(Color("1b1a24"))
	img.fill_rect(Rect2i(0,196,640,164),Color("292532"))
	var layout: Array = []
	for who: Combatant in scene.battle.enemies + scene.battle.party:
		var sprite: AnimatedSprite2D = scene._sprites[who]
		var tex := sprite.sprite_frames.get_frame_texture(sprite.animation,0).get_image()
		if sprite.flip_h:
			tex.flip_x()
		tex.convert(Image.FORMAT_RGBA8)
		assert(sprite.scale == Vector2.ONE)
		var pos := Vector2i(sprite.position + sprite.offset) - tex.get_size()/2
		img.blend_rect(tex,Rect2i(Vector2i.ZERO,tex.get_size()),pos)
		if not scene._enemy_bars.has(who):
			continue
		var bar: ProgressBar = scene._enemy_bars[who]
		var name: Label = scene._enemy_names[who]
		var rect := Rect2i(bar.position,bar.size)
		img.fill_rect(rect,Color("8ee5a7"))
		var info := {"text":name.text,"position":[name.position.x,name.position.y],"bar":[rect.position.x,rect.position.y,rect.size.x,rect.size.y],"pose":sprite.animation}
		var collisions: Dictionary = {}
		for tag: StringName in [&"idle_e",&"pose_windup",&"pose_strike",&"pose_hit",&"pose_defeat"]:
			var body := sprite.sprite_frames.get_frame_texture(tag,0).get_image()
			var b := body.get_used_rect()
			b.position += pos
			assert(not b.intersects(rect))
			var margins: Array = []
			for suffix: String in ["","  !","  OPEN","  GUN  !  OPEN"]:
				var width := name.get_theme_font("font").get_string_size(name.text+suffix,HORIZONTAL_ALIGNMENT_LEFT,-1,name.get_theme_font_size("font_size")).x
				var left := minf(sprite.position.x-58,sprite.position.x-12-width)
				margins.append([suffix,left,left+width])
			collisions[tag] = {"alpha_x":[b.position.x,b.end.x],"label_x":margins}
		info["extents"] = collisions
		print(name.text," ",sprite.position," ",sprite.animation," ",rect," ",name.position," ",name.size)
		layout.append(info)
	img.save_png(DEST+"battle_base.png")
	var f := FileAccess.open(DEST+"battle.json",FileAccess.WRITE)
	f.store_string(JSON.stringify(layout,"\t")+"\n")
	scene.queue_free()
	await process_frame
	quit()
