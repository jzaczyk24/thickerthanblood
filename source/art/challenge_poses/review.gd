extends SceneTree

func _initialize() -> void:
 var names: Array[String]=["mastery_flushing_1","mastery_flushing_2","mastery_flushing_3","mastery_flushing_4","mastery_jackson_heights","mastery_jamaica","mastery_lic","mastery_whitestone","retired_boxer","sparring_partner","wrestler_1","wrestler_2","wrestler_3","wrestling_champion"]
 var signatures: Array[String]=["side_kick","body_hook","roundhouse","knee","hammer","uppercut","shove","overhand","hook","cross","tackle","clothesline","elbow","bear_hug"]
 var out: String=OS.get_cmdline_user_args()[0]
 var sheets: Array[SpriteFrames]=[]
 for id: String in names:
  sheets.append(load("res://assets/bosses/challenge/"+id+".tres"))
 var sequence: Array[int]=[0,1,4,2,1,3,5,0,7,0,4,2,3,6]
 for group: int in 4:
  var place: String=["astoria_stoops","lic_warehouse","flushing_roosevelt","jamaica_market"][group]
  var bg: Image=(load("res://assets/combat/backgrounds/"+place+".png") as Texture2D).get_image()
  bg.convert(Image.FORMAT_RGBA8)
  var ids: Array=[[8,9],[10,11,12,13],[0,1,2,3],[7,4,5,6]][group]
  for tick: int in sequence.size():
   var canvas: Image=bg.duplicate()
   for slot: int in ids.size():
    var i: int=ids[slot]
    var key: String=["idle_e","pose_guard","pose_strike","pose_hit","pose_windup","pose_winded","pose_down","pose_"+signatures[i]][sequence[tick]]
    var pic: Image=sheets[i].get_frame_texture(key,0).get_image()
    pic.convert(Image.FORMAT_RGBA8)
    pic.resize(roundi(pic.get_width()*1.6),roundi(pic.get_height()*1.6),Image.INTERPOLATE_NEAREST)
    var x: int=102+146*slot if ids.size()==4 else 230+180*slot
    canvas.blend_rect(pic,Rect2i(Vector2i.ZERO,pic.get_size()),Vector2i(x-pic.get_width()/2,211-pic.get_height()))
   canvas.resize(1280,520,Image.INTERPOLATE_NEAREST)
   assert(canvas.save_png(out+"/%02d.png"%(group*sequence.size()+tick))==OK)
 quit()
