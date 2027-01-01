extends Node2D

const CARD := ["wrestler_1","wrestler_2","wrestler_3","wrestling_champion"]
const NAMES := ["OPENING BOUT   /   $25","SECOND BOUT   /   $50","CONTENDER   /   $75","CHAMPIONSHIP   /   $150"]
const START := Vector2(256,352)
const BLOCKS := [
 Rect2(128,78,256,126), Rect2(64,272,64,16), Rect2(169.6,272,64,16),
 Rect2(275.2,272,64,16), Rect2(380.8,272,64,16),
 Rect2(80,230,32,14), Rect2(405,132,38,16),
 Rect2(8,142,34,12),Rect2(470,142,34,12)]
var pos := START
var mode := -1
var bout := 0
var row := 6
var walk := 0.0
var entrance := 0.0
var textures := {}
var chime := AudioStreamPlayer.new()
var layers := [
 ["ring",256,204],["promoter",96,240],["tank",424,148],
 ["pa",25,154],["pa",487,154],["chairs2",96,288],["chairs0",202,288],
 ["chairs3",307,288],["pair",413,288]]

func _ready()->void:
 for dir:String in ["art","review"]:
  for file:String in DirAccess.get_files_at("res://"+dir):
   if file.ends_with(".png"):
    var key:=file.get_basename() if dir=="art" else "ref_"+file.get_basename()
    textures[key]=ImageTexture.create_from_image(Image.load_from_file("res://"+dir+"/"+file))
 add_child(chime)
 chime.stream=AudioStreamWAV.load_from_file(ProjectSettings.globalize_path("res://art/bell.wav"))
 chime.volume_db=-10

func free_at(p:Vector2)->bool:
 if p.x<10 or p.x>502 or p.y<70 or p.y>378:return false
 for r:Rect2 in BLOCKS:
  if r.grow(8).has_point(p):return false
 return true

func _process(dt:float)->void:
 entrance=maxf(0,entrance-dt)
 if mode==0:
  var v:=Input.get_vector("ui_left","ui_right","ui_up","ui_down")
  v+=Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
  v+=Input.get_vector("stick_l","stick_r","stick_u","stick_d",0.25)
  if v.length()>0.1:
   entrance=minf(entrance,1.5)
   row=posmod(roundi(v.angle()/(PI/4)),8)
   var d:=v.normalized()*minf(dt,0.04)*145
   if free_at(pos+Vector2(d.x,0)):pos.x+=d.x
   if free_at(pos+Vector2(0,d.y)):pos.y+=d.y
   walk+=dt*9
  else:walk=0
  if pos.y>369 and absf(pos.x-256)<32:mode=-1
 queue_redraw()

func _enter_tree()->void:
 for i in 4:
  var action:String=["stick_l","stick_r","stick_u","stick_d"][i]
  if InputMap.has_action(action):continue
  InputMap.add_action(action)
  var ev:=InputEventJoypadMotion.new()
  ev.axis=JOY_AXIS_LEFT_X if i<2 else JOY_AXIS_LEFT_Y
  ev.axis_value=-1 if i%2==0 else 1
  InputMap.action_add_event(action,ev)

func _unhandled_input(e:InputEvent)->void:
 if not e.is_pressed() or e.is_echo():return
 var key:int=e.keycode if e is InputEventKey else 0
 if e.is_action_pressed("ui_cancel") or key==KEY_B:
  if mode==0:mode=-1
  elif mode>0:mode-=1
  return
 if mode==1:
  if e.is_action_pressed("ui_left"):bout=posmod(bout-1,4)
  if e.is_action_pressed("ui_right"):bout=(bout+1)%4
 if e.is_action_pressed("ui_accept") or key==KEY_E:
  if mode==-1:
   entrance=2.4
   pos=START
   mode=0
  elif mode==0 and pos.distance_to(Vector2(96,240))<62:mode=1
  elif mode==1:
   mode=2
   if DisplayServer.get_name()!="headless":chime.play()
  elif mode==2:mode=1

func caption(s:String)->void:
 draw_rect(Rect2(0,334,640,26),Color("101c19f5"))
 draw_string(ThemeDB.fallback_font,Vector2(0,352),s,HORIZONTAL_ALIGNMENT_CENTER,640,13,Color("ffe0a1"))

func _draw()->void:
 if mode==-1:
  draw_texture(textures.outside,Vector2.ZERO)
  caption("STAG LODGE     /     QUEENS, 2002                 [A]  ENTER")
  return
 if mode==2:
  draw_texture(textures.title if bout==3 else textures.battle,Vector2.ZERO)
  draw_set_transform(Vector2(191,135),0,Vector2(-1,1))
  draw_texture_rect_region(textures.ref_battle,Rect2(0,0,48,64),Rect2(48,0,48,64))
  draw_set_transform(Vector2.ZERO)
  var rival:Texture2D=textures["ref_"+CARD[bout]]
  draw_texture(rival,Vector2(435,199-rival.get_height()))
  draw_rect(Rect2(0,260,640,100),Color("101c19"))
  draw_string(ThemeDB.fallback_font,Vector2(0,300),NAMES[bout],HORIZONTAL_ALIGNMENT_CENTER,640,20,Color("ffdb89"))
  caption("RINGSIDE PREVIEW      /      [B]  RETURN TO CARD")
  return
 var cam:=clampf(roundf(pos.y-288),-80,40)
 if entrance>0:cam=lerpf(cam,-80,smoothstep(0.0,1.5,entrance))
 var off:=Vector2(64,-cam)
 draw_texture(textures.staffed,off-Vector2(64,80))
 var items:=layers.duplicate()
 items.append(["player",pos.x,pos.y])
 items.sort_custom(func(a:Array,b:Array)->bool:return a[2]<b[2])
 for a:Array in items:
  var p:Vector2=(off+Vector2(a[1],a[2])).round()
  if a[0]=="player":
   var col:=0 if walk==0 else 1+int(walk)%4
   draw_texture_rect_region(textures.ref_sergio,Rect2(p-Vector2(30,76),Vector2(60,80)),Rect2(48*col,64*row,48,64))
  else:
   var t:Texture2D=textures[a[0]]
   if a[0] in ["promoter","tank"]:
    draw_texture_rect(t,Rect2(p-Vector2(30,76),Vector2(60,80)),false)
   else:draw_texture(t,p-Vector2(t.get_width()/2.0,t.get_height()))
 if mode==1:
  draw_rect(Rect2(0,204,640,156),Color("101c19fa"))
  draw_texture(textures.promoter_face,Vector2(10,221))
  draw_string(ThemeDB.fallback_font,Vector2(155,243),"STAG LODGE    /    TONIGHT'S CARD",0,-1,15,Color("efc473"))
  draw_string(ThemeDB.fallback_font,Vector2(155,283),"<    "+NAMES[bout]+"    >",0,-1,19)
  draw_texture(textures.belt if bout==3 else textures.bell,Vector2(535,256))
  draw_string(ThemeDB.fallback_font,Vector2(155,327),"[A]  PREVIEW BOUT       [B]  BACK",0,-1,13)
 elif pos.distance_to(Vector2(96,240))<62:caption("[A]  TALK TO PROMOTER")
 elif pos.y>320:caption("PROMOTER   /   LEFT OF RING                 SOUTH   /   EXIT")
