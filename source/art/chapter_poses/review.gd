extends SceneTree

func _initialize() -> void:
 var names: Array[String]=["foreman","boxer","burgundy","umbrella"]
 var signatures: Array[String]=["hard_hat","uppercut","cuff","lean"]
 var bg: Image=(load("res://assets/combat/backgrounds/whitestone_after_hours.png") as Texture2D).get_image()
 bg.convert(Image.FORMAT_RGBA8)
 var out: String=OS.get_cmdline_user_args()[0]
 var sheets: Array[SpriteFrames]=[]
 for id: String in names:
  sheets.append(load("res://assets/bosses/chapter/"+id+".tres"))
 var sequence: Array[int]=[0,1,4,2,1,3,5,0,7,0,4,2,3,6]
 for tick: int in sequence.size():
  var canvas: Image=bg.duplicate()
  for i: int in 4:
   var key: String=["idle_e","pose_guard","pose_strike","pose_hit","pose_windup","pose_winded","pose_down","pose_"+signatures[i]][sequence[tick]]
   var pic: Image=sheets[i].get_frame_texture(key,0).get_image()
   pic.convert(Image.FORMAT_RGBA8)
   pic.resize(pic.get_width()*2,128,Image.INTERPOLATE_NEAREST)
   canvas.blend_rect(pic,Rect2i(Vector2i.ZERO,pic.get_size()),Vector2i(119+146*i-pic.get_width()/2,79))
  canvas.resize(1280,520,Image.INTERPOLATE_NEAREST)
  assert(canvas.save_png(out+"/%02d.png"%tick)==OK)
 quit()
