extends Node2D

const ROOMS := ["Gate","Driveway","Garden","Terrace","Foyer","Ettore's office","Dining room","Sitting room","Landing","Alex","Sergio","Primary bedroom","Kitchen"]
const TIMES := ["1990","2002","After Ettore"]
const FLOOR := [
 [Rect2(90,301,530,49),Rect2(280,220,80,110)],
 [Rect2(20,300,600,50),Rect2(180,279,270,55),Rect2(274,250,92,60)],
 [Rect2(300,145,40,200),Rect2(275,207,90,138),Rect2(66,198,508,15)],
 [Rect2(60,282,555,65),Rect2(235,235,380,80)],
 [Rect2(45,247,550,98),Rect2(242,198,117,65)],
 [Rect2(28,257,584,88)],
 [Rect2(28,227,584,118)],
 [Rect2(28,254,584,91)],
 [Rect2(150,243,455,101),Rect2(82,230,520,30)],
 [Rect2(20,313,600,35),Rect2(165,286,450,50),Rect2(238,249,155,65)],
 [Rect2(20,323,600,25),Rect2(225,260,390,83)],
 [Rect2(20,305,600,43),Rect2(423,264,188,65)],
 [Rect2(24,191,592,155)]
]
# Both endpoints double as safe arrival positions.
const LINKS := [
 [0,Vector2(320,232),1,Vector2(320,343)],
 [1,Vector2(320,257),4,Vector2(320,332)],
 [1,Vector2(594,321),2,Vector2(320,328)],
 [2,Vector2(320,157),3,Vector2(591,318)],
 [3,Vector2(85,293),12,Vector2(72,200)],
 [12,Vector2(590,206),4,Vector2(299,207)],
 [4,Vector2(558,257),8,Vector2(166,323)],
 [4,Vector2(64,279),5,Vector2(587,300)],
 [4,Vector2(573,327),7,Vector2(57,304)],
 [7,Vector2(587,303),6,Vector2(52,296)],
 [6,Vector2(587,296),12,Vector2(50,307)],
 [8,Vector2(97,237),9,Vector2(320,337)],
 [8,Vector2(310,245),10,Vector2(320,337)],
 [8,Vector2(543,245),11,Vector2(320,337)]
]
var room := 0
var era := 1
var feet := Vector2(320,325)
var heading := 6
var phase := 0.0
var guide := true
var art: Dictionary[String,Texture2D] = {}

func _ready() -> void:
 for file: String in ResourceLoader.list_directory("res://art"):
  if file.ends_with(".png"):
   art[file.get_basename()] = load("res://art/"+file)

func doors() -> Array:
 var result := []
 for link: Array in LINKS:
  for i: int in [0,2]:
   if link[i] == room:
    result.append([link[i+1],link[2-i],link[3-i]])
 return result

func inside(p: Vector2) -> bool:
 for rect: Rect2 in FLOOR[room]:
  if rect.has_point(p):
   return true
 return false

func _unhandled_input(event: InputEvent) -> void:
 if not event.is_pressed() or event.is_echo():
  return
 if event is InputEventKey:
  match event.keycode:
   KEY_1, KEY_2, KEY_3: era = event.keycode - KEY_1
   KEY_H: guide = not guide
   KEY_SPACE, KEY_ENTER, KEY_E: enter()
 elif event is InputEventJoypadButton:
  match event.button_index:
   JOY_BUTTON_A: enter()
   JOY_BUTTON_Y: era = (era+1)%3
   JOY_BUTTON_X: guide = not guide
 queue_redraw()

func enter() -> void:
 for door: Array in doors():
  if feet.distance_to(door[0]) <= 36:
   room = door[1]
   feet = door[2]
   phase = 0
   return

func _physics_process(delta: float) -> void:
 var v := Input.get_vector("ui_left","ui_right","ui_up","ui_down")
 v += Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
 var stick := Vector2(Input.get_joy_axis(0,JOY_AXIS_LEFT_X),Input.get_joy_axis(0,JOY_AXIS_LEFT_Y))
 if stick.length()>0.24:
  v += stick
 if v.is_zero_approx():
  if phase != 0:
   phase = 0
   queue_redraw()
  return
 heading = posmod(roundi(v.angle() / (PI/4)),8)
 var step := v.limit_length()*delta*134
 for offset: Vector2 in [Vector2(step.x,0),Vector2(0,step.y)]:
  if inside(feet+offset):
   feet += offset
 phase += delta*9
 queue_redraw()

func _draw() -> void:
 var screen := Rect2(0,0,640,360)
 if room == 12:
  draw_texture(art.back,Vector2.ZERO)
  if era != 2:
   draw_texture(art.keys,Vector2(129,92))
  if era == 0:
   draw_texture(art.groceries,Vector2(199,103))
   draw_rect(screen,Color(0.92,0.48,0.15,0.09))
  elif era == 1:
   draw_texture(art.plates,Vector2(371,122))
   draw_texture(art.towel,Vector2(265,124))
  else:
   draw_rect(screen,Color(0.04,0.1,0.23,0.53))
 else:
  var atlas: Texture2D = art[["grounds","main","up"][room>>2]+["early","now","late"][era]]
  var size := atlas.get_size()/2
  draw_texture_rect_region(atlas,screen,Rect2(Vector2(room%2,(room%4)>>1)*size,size).grow(-5))
 if room == 1 and era != 0:
  draw_set_transform(Vector2(547,282),0,Vector2(1,0.09))
  draw_circle(Vector2.ZERO,81,Color(0,0,0,0.55))
  draw_set_transform(Vector2.ZERO)
  draw_texture_rect(art.alex_coupe_side_w,Rect2(464,225,166,60),false,Color.WHITE if era==1 else Color(0.66,0.72,0.85))
 var prompt := ""
 if guide:
  for door: Array in doors():
   var p: Vector2 = door[0]
   var near := feet.distance_to(p)<=36
   draw_circle(p,8,Color("#241312"))
   draw_circle(p,6,Color.WHITE if near else Color("#edb963"),false,2)
   if near:
    prompt = "A / E   "+ROOMS[door[1]]
 var frame := 0 if phase == 0 else 1+int(phase)%4
 var scale_px := Vector2(36,48) if era==0 else Vector2(48,64)
 draw_set_transform(feet.round(),0,Vector2(1,0.3))
 draw_circle(Vector2.ZERO,14,Color(0,0,0,0.4))
 draw_set_transform(Vector2.ZERO)
 draw_texture_rect_region(art.sergio_1990_sheet if era==0 else art.sergio_sheet,Rect2(feet.round()-scale_px*Vector2(0.5,1),scale_px),Rect2(frame*48,heading*64,48,64))
 if guide:
  draw_rect(Rect2(0,0,640,27),Color("#160e11df"))
  draw_string(ThemeDB.fallback_font,Vector2(12,19),TIMES[era]+"   /   "+ROOMS[room],0,-1,14)
  draw_string(ThemeDB.fallback_font,Vector2(315,19),prompt if prompt else "Y / 1 2 3   Era      X / H   Hide guide",HORIZONTAL_ALIGNMENT_RIGHT,310,14,Color("#ffd294"))
