extends SceneTree

const IDS=["sergio","alex","darius","tina","darius_mirrored"]
const EXTRA=[["watch","intercept"],["call","command"],["knee","hold_this"],["first_aid","intervene"],["knee","hold_this"]]
var sheets=[]

func _initialize():
 for i in IDS.size():
  var frames=load("res://assets/combat/party/"+IDS[i]+"_battle.tres")
  assert(frames is SpriteFrames)
  sheets.append(frames)
  var unique={}
  for key in ["idle_w","idle_s","pose_guard","pose_windup","pose_strike","pose_hit","pose_winded","pose_down","pose_"+EXTRA[i][0],"pose_"+EXTRA[i][1]]:
   assert(frames.has_animation(key))
   assert(frames.get_frame_count(key)>=2)
   var seconds=0.0
   for n in frames.get_frame_count(key):
    var tex=frames.get_frame_texture(key,n)
    var pic=tex.get_image()
    var box=pic.get_used_rect()
    assert(pic.get_size()==Vector2i(64,64))
    assert(box.end.y==64 and box.size.y>=28 and box.size.x>=12)
    unique[tex.region.position]=true
    seconds+=frames.get_frame_duration(key,n)/frames.get_animation_speed(key)
   if key in ["pose_hit","pose_intercept"]:assert(seconds<=0.451)
   elif key.begins_with("pose_") and key!="pose_winded":assert(seconds<=0.601)
  assert(unique.size()==16)
  print("PASS ", IDS[i], " 16 atlas cells, 10 clips")
 if "--reel" in OS.get_cmdline_user_args():reel()
 quit()

func sample(i,key,t):
 var f=sheets[i]
 var elapsed=0.0
 for n in f.get_frame_count(key):
  elapsed+=f.get_frame_duration(key,n)/f.get_animation_speed(key)
  if t<elapsed:return f.get_frame_texture(key,n).get_image()
 if key in ["idle_w","pose_winded"]:return sample(i,key,t-elapsed)
 if key in ["pose_down","pose_guard"]:return f.get_frame_texture(key,f.get_frame_count(key)-1).get_image()
 return sample(i,"idle_w",t-elapsed)

func reel():
 var backgrounds=[Image.load_from_file("bg.png"),Image.load_from_file("night.png")]
 var slots=[Vector2i(470,150),Vector2i(530,182),Vector2i(458,214),Vector2i(518,246)]
 for frame in 520:
  var lineup=frame<180
  var side=1 if frame>=360 else 0
  var tick=frame%180
  var section=tick/20
  var canvas=backgrounds[side].duplicate()
  canvas.convert(Image.FORMAT_RGBA8)
  for i in 4:
   var key=["idle_w","pose_guard","pose_strike","pose_"+EXTRA[i][0],"pose_"+EXTRA[i][1],"pose_hit","pose_winded","pose_down","idle_w"][section]
   var pic=sample(4 if side and i==2 else i,key,(tick%20)/20.0)
   pic.convert(Image.FORMAT_RGBA8)
   if side:pic.flip_x()
   var pos=slots[i]
   if side:pos.x=640-pos.x
   if lineup:
    pic.resize(128,128,Image.INTERPOLATE_NEAREST)
    canvas.blend_rect(pic,Rect2i(0,0,128,128),Vector2i(40+144*i,92))
   else:
    canvas.blend_rect(pic,Rect2i(0,0,64,64),pos-Vector2i(32,64))
  if not lineup:
   canvas=canvas.get_region(Rect2i(0 if side else 320,80,320,180))
   canvas.resize(640,360,Image.INTERPOLATE_NEAREST)
  else:
   var plate=Image.create(640,360,false,Image.FORMAT_RGBA8)
   plate.fill(Color("111521"))
   plate.blit_rect(canvas,Rect2i(0,0,640,260),Vector2i(0,50))
   canvas=plate
  assert(canvas.save_png("frames/%03d.png"%frame)==OK)
