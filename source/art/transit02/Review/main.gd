extends Node2D

# These are presentation sequences, never destination or save state.
const TRIPS = {
 "7   Main St to LIC":["fare","main","seven","jackson7","seven","lic","lic_hall"],
 "7 / N   Flushing to Astoria":["main","seven","lic","transfer","n","astoria","astoria_hall"],
 "E   Jackson Heights to Jamaica":["jackson7","jackson_hall","jackson_e","e","jamaica","jamaica_hall"],
 "Q14   Whitestone to Flushing":["whitestone","bus"],
 "Q44   Jamaica to Whitestone":["q44","bus"],
 "Flushing   After hours":["club","arcade","pool","agency","restaurant","service","court","food_court"],
 "Queens   Property studies":["malba","warehouse"]
}
const NAMES = {
 "jackson_hall":"Jackson Heights mezzanine","astoria_hall":"Astoria entrance","jamaica_hall":"Jamaica mezzanine","lic_hall":"LIC entrance",
 "main":"Flushing / Main St","jackson7":"Jackson Heights / 7","jackson_e":"Jackson Heights / E",
 "fare":"Fare control","lic":"Queensboro Plaza","transfer":"Transfer","astoria":"Astoria",
 "seven":"7 train","e":"E train","n":"N train","jamaica":"Jamaica","bus":"Bus interior",
 "club":"Flushing club","arcade":"Shopping arcade","pool":"Pool hall","restaurant":"Basement restaurant",
 "court":"Loading court","service":"Stock corridor","agency":"Travel agency","whitestone":"Whitestone","q44":"Jamaica bus stop","food_court":"Food court study","malba":"Malba","warehouse":"LIC warehouse"
}
var route=0
var step=0
var feet=Vector2(320,310)
var facing=2
var distance=0.0
var pictures={}
var tina:Texture2D
var hud=true

func _ready():
 for id in NAMES:
  var pic=Image.load_from_file("res://art/"+id+".png")
  assert(pic.get_size()==Vector2i(640,360))
  pictures[id]=ImageTexture.create_from_image(pic)
 tina=ImageTexture.create_from_image(Image.load_from_file("res://tina.png"))

func path_ids():
 return TRIPS.values()[route]

func change(trip,advance):
 route=posmod(route+trip,TRIPS.size())
 step=0 if trip else posmod(step+advance,path_ids().size())
 feet=Vector2(320,310)
 distance=0.0
 queue_redraw()

func _unhandled_input(event):
 if event.is_echo(): return
 if event.is_action_pressed("ui_accept"): change(0,1)
 elif event.is_action_pressed("ui_cancel"): change(0,-1)
 elif event is InputEventKey and event.pressed:
  match event.keycode:
   KEY_Q: change(-1,0)
   KEY_E: change(1,0)
   KEY_H:
    hud=not hud
    queue_redraw()
 elif event is InputEventJoypadButton and event.pressed:
  match event.button_index:
   JOY_BUTTON_LEFT_SHOULDER: change(-1,0)
   JOY_BUTTON_RIGHT_SHOULDER: change(1,0)

func _process(delta):
 var v=Input.get_vector("ui_left","ui_right","ui_up","ui_down")
 v+=Vector2(Input.get_joy_axis(0,JOY_AXIS_LEFT_X),Input.get_joy_axis(0,JOY_AXIS_LEFT_Y))
 if v.length()<0.22:
  if distance:
   distance=0.0
   queue_redraw()
  return
 facing=posmod(roundi(v.angle()*4/PI),8)
 var last=feet
 feet=(feet+v.limit_length()*delta*125).clamp(Vector2(28,278),Vector2(612,344))
 distance+=feet.distance_to(last)
 queue_redraw()

func _draw():
 var id=path_ids()[step]
 draw_texture(pictures[id],Vector2.ZERO)
 if not hud:return
 var col=1+int(distance/12)%4 if distance else 0
 draw_set_transform(feet,0,Vector2(1,0.24))
 draw_circle(Vector2.ZERO,20,Color(0,0,0,0.4))
 draw_set_transform(Vector2.ZERO)
 draw_texture_rect_region(tina,Rect2(feet-Vector2(30,76),Vector2(60,80)),Rect2(col*48,facing*64,48,64))
 draw_rect(Rect2(0,0,640,30),Color("0b1423ed"))
 var title=TRIPS.keys()[route]
 draw_string(ThemeDB.fallback_font,Vector2(12,20),title,0,266,13,Color("ffcf6b"))
 draw_string(ThemeDB.fallback_font,Vector2(281,20),NAMES[id],0,200,13)
 draw_string(ThemeDB.fallback_font,Vector2(465,20),"Q/E trip   Enter   %d/%d"%[step+1,path_ids().size()],2,160,12)
 var line={"main":"7","jackson7":"7","seven":"7","lic":"7" if route==0 else "7 N","n":"N","astoria":"N","jackson_e":"E","e":"E","jamaica":"E","transfer":"N","bus":"Q14" if route==3 else "Q44"}.get(id,"")
 if line:
  var x=24
  for badge in line.split(" "):
   var color={"7":"9a3ca9","N":"ffcb14","E":"1456a7"}.get(badge,"205997")
   var radius=19 if badge.length()>1 else 14
   draw_circle(Vector2(x,55),radius+2,Color("121821"))
   draw_circle(Vector2(x,55),radius,Color(color))
   draw_string(ThemeDB.fallback_font,Vector2(x-radius,60),badge,HORIZONTAL_ALIGNMENT_CENTER,radius*2,13 if radius==19 else 17,Color.BLACK if badge=="N" else Color.WHITE)
   x+=34
