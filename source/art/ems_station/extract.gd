extends SceneTree
func source(id:String)->Image:
 var a:=Image.load_from_file("res://masters/"+id+".png")
 a.convert(Image.FORMAT_RGBA8)
 return a
func trim(a:Image)->Image:
 for y in a.get_height():
  for x in a.get_width():
   if a.get_pixel(x,y).a<0.28:a.set_pixel(x,y,Color.TRANSPARENT)
 return a.get_region(a.get_used_rect())
func output(a:Image,id:String,w:int,h:int)->void:
 a.resize(w,h,Image.INTERPOLATE_LANCZOS)
 assert(a.save_png("res://Station/art/"+id+".png")==OK)
func _initialize()->void:
 for id:String in ["exterior","handoff","coffee","dispatch"]:
  if FileAccess.file_exists("res://masters/"+id+".png"):output(source(id),id,640,360)
 var bay:=source("bay")
 var back:=bay.get_region(Rect2i(0,0,1672,443))
 var floor_img:=bay.get_region(Rect2i(0,443,1672,498))
 back.resize(640,143,Image.INTERPOLATE_LANCZOS)
 floor_img.resize(640,217,Image.INTERPOLATE_LANCZOS)
 var bg:=Image.create(640,360,false,Image.FORMAT_RGBA8)
 bg.blit_rect(back,Rect2i(0,0,640,143),Vector2i.ZERO)
 bg.blit_rect(floor_img,Rect2i(0,0,640,217),Vector2i(0,143))
 output(bg,"bay",640,360)
 output(trim(source("rig")),"ambulance",148,154)
 var crew:=source("crew")
 var kit:=source("props")
 for i in 4:
  var p:=trim(kit.get_region(Rect2i(i%2*627,i/2*627,627,627)))
  output(p,["lockers","stretcher","jump_bag","night_shift"][i],[96,122,46,147][i],[98,74,32,48][i])
  var c:=trim(crew.get_region(Rect2i(609*(i%2),0 if i<2 else 542,609,542 if i<2 else 750)))
  if i<2:
   output(c,"partner_neutral" if i==0 else "partner_smile",128,128)
  else:
   var actor:=Image.create(48,64,false,Image.FORMAT_RGBA8)
   c.resize(roundi(61.0*c.get_width()/c.get_height()),61,Image.INTERPOLATE_LANCZOS)
   actor.blit_rect(c,Rect2i(Vector2i.ZERO,c.get_size()),Vector2i((48-c.get_width())/2,1))
   output(actor,"partner" if i==2 else "dispatcher",48,64)
 quit()
