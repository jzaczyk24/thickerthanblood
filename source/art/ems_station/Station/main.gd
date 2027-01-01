extends Node2D

const PLACES = {"lockers":Vector2i(208,160),"dispatcher":Vector2i(70,186),"ambulance":Vector2i(384,202),"jump_bag":Vector2i(503,198),"partner":Vector2i(256,232),"stretcher":Vector2i(84,285)}
const BLOCKS = [Rect2(160,130,96,30),Rect2(58,170,24,16),Rect2(314,122,140,80),Rect2(483,180,40,18),Rect2(244,218,24,14),Rect2(28,242,112,43)]
const TARGETS = {"partner":Vector2(256,232),"dispatch":Vector2(70,186),"coffee":Vector2(585,145),"exit":Vector2(320,360)}
const START = Vector2(320,328)
var feet := START
var mode := "exterior"
var stage := 0
var art := {}
var row := 6
var stride := 0.0
var texture:ImageTexture

func _ready():
 for folder in ["art","review"]:
  for file in DirAccess.get_files_at("res://"+folder):
   if file.ends_with(".png"):
    var pic = Image.load_from_file("res://"+folder+"/"+file)
    pic.convert(Image.FORMAT_RGBA8)
    art[file.get_basename()] = pic
 for id in ["partner","dispatcher"]:
  art[id].resize(60,80,Image.INTERPOLATE_NEAREST)
 texture = ImageTexture.create_from_image(compose())

func clear_at(p):
 if not Rect2(12,146,617,211).has_point(p): return false
 for box in BLOCKS:
  if box.grow(8).has_point(p): return false
 return true

func nearby():
 for key in TARGETS:
  if key=="exit":
   if abs(feet.x-320)<=32 and feet.y>=340: return key
  elif feet.distance_to(TARGETS[key])<45: return key
 return ""

func accept():
 match mode:
  "exterior":
   feet=START
   row=6
   mode="bay"
  "bay":
   var key=nearby()
   if key=="exit":
    mode="handoff" if stage==1 else "exterior"
   elif key!="": mode=key
  "partner":
   stage=max(stage,1)
   mode="bay"
  "handoff":
   stage=2
   mode="exterior"
  _: mode="bay"

func _process(delta):
 if Input.is_key_pressed(KEY_R):
  mode="exterior"
  stage=0
 elif Input.is_action_just_pressed("ui_accept") or Input.is_action_just_pressed("inspect"):
  accept()
 elif Input.is_action_just_pressed("ui_cancel") and mode in ["partner","coffee","dispatch"]:
  mode="bay"
 elif mode=="bay":
  var v=Input.get_vector("ui_left","ui_right","ui_up","ui_down")+Input.get_vector("west","east","north","south")
  v+=Vector2(Input.get_joy_axis(0,JOY_AXIS_LEFT_X),Input.get_joy_axis(0,JOY_AXIS_LEFT_Y))
  if v.length()<0.22:
   if stride==0: return
   stride=0
  else:
   row=posmod(roundi(v.angle()*4/PI),8)
   var d=v.limit_length()*min(delta,0.05)*114
   if clear_at(feet+Vector2(d.x,0)): feet.x+=d.x
   if clear_at(feet+Vector2(0,d.y)): feet.y+=d.y
   stride+=d.length()
 else: return
 texture.update(compose())
 queue_redraw()

func _enter_tree():
 var bindings={"inspect":KEY_E,"west":KEY_A,"east":KEY_D,"north":KEY_W,"south":KEY_S}
 for name_key in bindings:
  var event=InputEventKey.new()
  event.keycode=bindings[name_key]
  if not InputMap.has_action(name_key):
   InputMap.add_action(name_key)
   InputMap.action_add_event(name_key,event)

func paste(canvas,pic,at):
 canvas.blend_rect(pic,Rect2i(Vector2i.ZERO,pic.get_size()),at)

func compose()->Image:
 if mode not in ["bay","partner"]: return art[mode]
 var canvas=art.bay.duplicate()
 var layers=PLACES.duplicate()
 layers.tina=Vector2i(feet.round())
 var keys=layers.keys()
 keys.sort_custom(func(a,b):return layers[a].y<layers[b].y)
 for key in keys:
  var pic=art[key]
  if key=="tina":
   var col=0 if stride==0 else 1+int(stride/12)%4
   pic=pic.get_region(Rect2i(col*48,row*64,48,64))
   pic.resize(60,80,Image.INTERPOLATE_NEAREST)
  var pos=layers[key]
  if key in ["tina","dispatcher","partner"]:
   for y in range(-4,5):
    var w=roundi(sqrt(25-y*y)*4)
    canvas.blend_rect(shadow,Rect2i(0,0,w*2,1),pos+Vector2i(-w,y-4))
  paste(canvas,pic,pos-Vector2i(pic.get_width()/2,pic.get_height()))
 if mode=="partner":
  canvas.fill_rect(Rect2i(0,204,640,156),Color("111b27"))
  paste(canvas,art.tina_face if stage else art.tina_duty,Vector2i(18,210))
  paste(canvas,art.partner_smile if stage else art.partner_neutral,Vector2i(494,210))
  if stage: paste(canvas,art.night_shift,Vector2i(246,250))
 return canvas

var shadow=make_shadow()
func make_shadow():
 var line=Image.create(40,1,false,Image.FORMAT_RGBA8)
 line.fill(Color(0,0,0,0.36))
 return line

func _draw():
 draw_texture(texture,Vector2.ZERO)
 var hint={"exterior":"EMS   /   Enter station","handoff":"Night Shift   /   Leave","coffee":"Coffee   /   Back","dispatch":"Dispatch   /   Back","partner":"Partner   /   Continue"}.get(mode,"")
 if mode=="bay":
  hint={"partner":"Partner","exit":"Leave","coffee":"Coffee","dispatch":"Dispatch"}.get(nearby(),"")
  if hint=="" and stage==1: hint="Exit at the south doors"
 if hint:
  var label=hint if hint=="Exit at the south doors" else "E / A    "+hint
  var y=8 if mode=="bay" else 330
  draw_rect(Rect2(198,y,244,24),Color("101925ed"))
  draw_string(ThemeDB.fallback_font,Vector2(198,y+17),label,HORIZONTAL_ALIGNMENT_CENTER,244,13,Color("ffe4ab"))
